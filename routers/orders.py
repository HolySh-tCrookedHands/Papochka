import json
from decimal import Decimal
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from sqlalchemy.orm import selectinload


from databases.connection import get_db
from databases.models import MenuItem, Modifier, Order, OrderItem
from databases.schemas import OrderCreate, OrderStatusUpdate
from security.auth import verify_staff_role
from routers.ws import manager

router = APIRouter(prefix="/api/orders", tags=["Orders"])

def serialize_order(order: Order) -> dict:
    items_data = []
    for item in order.items:
        mods = item.modifiers
        if isinstance(mods, str):
            mods = json.loads(mods)
        items_data.append({
            "id": item.id,
            "name": item.menu_item.name if item.menu_item else "Неизвестно",
            "quantity": item.quantity,
            "modifiers": mods or [],
            "unit_price": float(item.unit_price),
        })
    return {
        "id": order.id,
        "order_number": order.order_number,
        "status": order.status,
        "total_price": float(order.total_price),
        "comment": order.comment,
        "created_at": order.created_at.isoformat() if order.created_at else None,
        "items": items_data,
    }

@router.get("")
async def get_active_orders(db: AsyncSession = Depends(get_db)):
    stmt = (
        select(Order)
        .where(Order.status.in_(["new", "preparing", "ready"]))
        .order_by(Order.id.asc())
    )
    res = await db.execute(stmt)
    return [serialize_order(o) for o in res.scalars().all()]

@router.post("", dependencies=[Depends(verify_staff_role)])
async def create_order(payload: OrderCreate, db: AsyncSession = Depends(get_db)):
    if not payload.items:
        raise HTTPException(status_code=400, detail="Заказ не может быть пустым")

    max_id_res = await db.execute(select(func.max(Order.id)))
    next_num = (max_id_res.scalar() or 0) + 1
    order_number = f"A-{next_num:02d}"

    total_order_price = Decimal("0.00")
    db_items = []

    for item_in in payload.items:
        menu_item = await db.get(MenuItem, item_in.menu_item_id)
        if not menu_item or not menu_item.is_available:
            raise HTTPException(status_code=404, detail=f"Позиция {item_in.menu_item_id} недоступна")

        unit_price = Decimal(menu_item.base_price)
        mods_snapshot = []

        if item_in.modifier_ids:
            mods_res = await db.execute(select(Modifier).where(Modifier.id.in_(item_in.modifier_ids)))
            for mod in mods_res.scalars().all():
                unit_price += Decimal(mod.extra_price)
                mods_snapshot.append({
                    "id": mod.id,
                    "name": mod.name,
                    "price": float(mod.extra_price)
                })

        total_order_price += unit_price * item_in.quantity
        db_items.append(
            OrderItem(
                menu_item_id=menu_item.id,
                quantity=item_in.quantity,
                modifiers=mods_snapshot,
                unit_price=unit_price,
            )
        )

    new_order = Order(
        order_number=order_number,
        status="new",
        total_price=total_order_price,
        comment=payload.comment,
        items=db_items,
    )
    db.add(new_order)
    await db.commit()

    # Явно подгружаем items и их menu_item для async SQLAlchemy, чтобы не ловить MissingGreenlet
    stmt = (
        select(Order)
        .options(selectinload(Order.items).selectinload(OrderItem.menu_item))
        .where(Order.id == new_order.id)
    )
    result = await db.execute(stmt)
    loaded_order = result.scalar_one()

    serialized = serialize_order(loaded_order)
    await manager.broadcast_all({"event": "order_created", "order": serialized})
    return serialized

@router.patch("/{order_id}/status", dependencies=[Depends(verify_staff_role)])
async def update_order_status(order_id: int, payload: OrderStatusUpdate, db: AsyncSession = Depends(get_db)):
    allowed = {"new", "preparing", "ready", "completed", "cancelled"}
    if payload.status not in allowed:
        raise HTTPException(status_code=400, detail="Недопустимый статус")

    order = await db.get(Order, order_id)
    if not order:
        raise HTTPException(status_code=404, detail="Заказ не найден")

    order.status = payload.status
    await db.commit()
    await db.refresh(order)

    serialized = serialize_order(order)
    await manager.broadcast_all({"event": "order_updated", "order": serialized})
    return serialized


async def _change_status(order_id: int, new_status: str, event_name: str, db: AsyncSession) -> dict:
    order = await db.get(Order, order_id)
    if not order:
        raise HTTPException(status_code=404, detail="Заказ не найден")

    order.status = new_status
    await db.commit()
    await db.refresh(order)

    serialized = serialize_order(order)
    await manager.broadcast_all({"event": event_name, "order": serialized})
    return serialized


@router.post("/{order_id}/start", dependencies=[Depends(verify_staff_role)])
async def start_preparing_order(order_id: int, db: AsyncSession = Depends(get_db)):
    """Кухня: взять заказ в работу (new -> preparing)"""
    return await _change_status(order_id, "preparing", "order_updated", db)


@router.post("/{order_id}/ready", dependencies=[Depends(verify_staff_role)])
async def mark_order_ready(order_id: int, db: AsyncSession = Depends(get_db)):
    """Кухня: заказ готов к выдаче (preparing -> ready)"""
    return await _change_status(order_id, "ready", "order_updated", db)


@router.post("/{order_id}/complete", dependencies=[Depends(verify_staff_role)])
async def complete_and_hide_order(order_id: int, db: AsyncSession = Depends(get_db)):
    """Бариста/Выдача: заказ выдан клиенту -> скрыть со всех экранов (ready -> completed)"""
    return await _change_status(order_id, "completed", "order_removed", db)


@router.post("/{order_id}/cancel", dependencies=[Depends(verify_staff_role)])
async def cancel_and_hide_order(order_id: int, db: AsyncSession = Depends(get_db)):
    """Отменить заказ и убрать с экранов (-> cancelled)"""
    return await _change_status(order_id, "cancelled", "order_removed", db)

