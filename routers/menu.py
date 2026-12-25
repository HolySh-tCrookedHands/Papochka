from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from databases.connection import get_db
from databases.models import MenuItem, Modifier
from databases.schemas import MenuResponse

router = APIRouter(prefix="/api/menu", tags=["Menu"])

@router.get("", response_model=MenuResponse)
async def get_menu(db: AsyncSession = Depends(get_db)):
    items_res = await db.execute(select(MenuItem).where(MenuItem.is_available == True))
    mods_res = await db.execute(select(Modifier).where(Modifier.is_available == True))
    return {
        "items": items_res.scalars().all(),
        "modifiers": mods_res.scalars().all(),
    }

