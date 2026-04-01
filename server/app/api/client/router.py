from fastapi import APIRouter

from app.api.client import auth, home, profile

router = APIRouter()
router.include_router(auth.router, prefix="/auth", tags=["client-auth"])
router.include_router(profile.router, prefix="/profile", tags=["client-profile"])
router.include_router(home.router, prefix="/home", tags=["client-home"])
