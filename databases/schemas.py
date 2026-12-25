from pydantic import BaseModel
from typing import List, Optional
from decimal import Decimal

class ModifierOut(BaseModel):
    id: int
    name: str
    mod_type: str
    extra_price: Decimal

    class Config:
        from_attributes = True

class MenuItemOut(BaseModel):
    id: int
    name: str
    category: str
    base_price: Decimal

    class Config:
        from_attributes = True

class MenuResponse(BaseModel):
    items: List[MenuItemOut]
    modifiers: List[ModifierOut]

class OrderItemCreate(BaseModel):
    menu_item_id: int
    quantity: int = 1
    modifier_ids: List[int] = []

class OrderCreate(BaseModel):
    items: List[OrderItemCreate]
    comment: Optional[str] = None

class OrderStatusUpdate(BaseModel):
    status: str  # new, preparing, ready, completed, cancelled

