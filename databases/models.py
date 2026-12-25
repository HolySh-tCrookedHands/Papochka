from sqlalchemy import Column, Integer, String, DECIMAL, Boolean, Enum, ForeignKey, TIMESTAMP, JSON
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
from databases.connection import Base

class MenuItem(Base):
    __tablename__ = "menu_items"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(100), nullable=False)
    category = Column(Enum("coffee", "tea", "dessert", "other"), nullable=False, default="coffee")
    base_price = Column(DECIMAL(10, 2), nullable=False)
    is_available = Column(Boolean, nullable=False, default=True)

class Modifier(Base):
    __tablename__ = "modifiers"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(100), nullable=False)
    mod_type = Column(Enum("size", "milk", "syrup", "extra"), nullable=False)
    extra_price = Column(DECIMAL(10, 2), nullable=False, default=0.00)
    is_available = Column(Boolean, nullable=False, default=True)

class Order(Base):
    __tablename__ = "orders"

    id = Column(Integer, primary_key=True, index=True)
    order_number = Column(String(10), nullable=False)
    status = Column(Enum("new", "preparing", "ready", "completed", "cancelled"), nullable=False, default="new")
    total_price = Column(DECIMAL(10, 2), nullable=False)
    comment = Column(String(255), nullable=True)
    created_at = Column(TIMESTAMP, server_default=func.now())
    updated_at = Column(TIMESTAMP, server_default=func.now(), onupdate=func.now())

    items = relationship("OrderItem", back_populates="order", cascade="all, delete-orphan", lazy="selectin")

class OrderItem(Base):
    __tablename__ = "order_items"

    id = Column(Integer, primary_key=True, index=True)
    order_id = Column(Integer, ForeignKey("orders.id", ondelete="CASCADE"), nullable=False)
    menu_item_id = Column(Integer, ForeignKey("menu_items.id", ondelete="RESTRICT"), nullable=False)
    quantity = Column(Integer, nullable=False, default=1)
    modifiers = Column(JSON, nullable=True)
    unit_price = Column(DECIMAL(10, 2), nullable=False)

    order = relationship("Order", back_populates="items")
    menu_item = relationship("MenuItem", lazy="selectin")

