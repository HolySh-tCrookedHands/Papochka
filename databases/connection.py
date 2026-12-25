from pathlib import Path
from sqlalchemy.ext.asyncio import create_async_engine, async_sessionmaker, AsyncSession
from sqlalchemy.orm import DeclarativeBase

BASE_DIR = Path(__file__).resolve().parent.parent
SOCKET_PATH = BASE_DIR / "databases" / "db" / "run" / "mysqld.sock"

DATABASE_URL = f"mysql+asyncmy://root@localhost/papochka_db?unix_socket={SOCKET_PATH}&charset=utf8mb4"

engine = create_async_engine(DATABASE_URL, echo=False, pool_pre_ping=True)
AsyncSessionLocal = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)

class Base(DeclarativeBase):
    pass

async def get_db():
    async with AsyncSessionLocal() as session:
        yield session

