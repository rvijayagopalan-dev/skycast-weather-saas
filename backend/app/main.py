from fastapi import FastAPI, Depends, Query
from fastapi.middleware.cors import CORSMiddleware
from .auth import current_user
from .config import settings
from .weather import fetch_current
app=FastAPI(title="SkyCast Weather API",version="1.0.0")
app.add_middleware(CORSMiddleware,allow_origins=[x.strip() for x in settings.frontend_origins.split(",") if x.strip()],allow_credentials=True,allow_methods=["GET"],allow_headers=["Authorization","Content-Type"])
@app.get("/health")
async def health(): return {"status":"ok"}
@app.get("/weather/current")
async def current_weather(latitude:float=Query(ge=-90,le=90),longitude:float=Query(ge=-180,le=180),user=Depends(current_user)):
    return await fetch_current(latitude,longitude)
