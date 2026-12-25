from fastapi import Header, HTTPException

ALLOWED_STAFF_ROLES = {"barista", "kitchen", "admin"}

async def verify_staff_role(x_role: str | None = Header(default="barista")):
    if x_role not in ALLOWED_STAFF_ROLES:
        raise HTTPException(status_code=403, detail="Недостаточно прав для этого действия")
    return x_role

