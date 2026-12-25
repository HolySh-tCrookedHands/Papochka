from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from routers import menu, orders, ws

app = FastAPI(
    title="Papochka Coffee Shop API",
    description="Бэкенд системы управления заказами для кофейни Papochka",
    version="0.1.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(menu.router)
app.include_router(orders.router)
app.include_router(ws.router)

@app.get("/health", tags=["System"])
async def health_check():
    return {"status": "ok", "service": "Papochka API"}

