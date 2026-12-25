from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from typing import Dict, List

router = APIRouter(tags=["WebSockets"])

class ConnectionManager:
    def __init__(self):
        # Храним подключения раздельно по ролям: barista, kitchen, display
        self.rooms: Dict[str, List[WebSocket]] = {
            "barista": [],
            "kitchen": [],
            "display": [],
        }

    async def connect(self, websocket: WebSocket, role: str):
        await websocket.accept()
        if role not in self.rooms:
            self.rooms[role] = []
        self.rooms[role].append(websocket)

    def disconnect(self, websocket: WebSocket, role: str):
        if role in self.rooms and websocket in self.rooms[role]:
            self.rooms[role].remove(websocket)

    async def broadcast_all(self, message: dict):
        for role, connections in self.rooms.items():
            for conn in list(connections):
                try:
                    await conn.send_json(message)
                except Exception:
                    self.disconnect(conn, role)

manager = ConnectionManager()

@router.websocket("/ws/{role}")
async def websocket_endpoint(websocket: WebSocket, role: str):
    await manager.connect(websocket, role)
    try:
        while True:
            await websocket.receive_text()
    except WebSocketDisconnect:
        manager.disconnect(websocket, role)

