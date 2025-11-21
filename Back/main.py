from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlmodel import SQLModel
from db import engine

app = FastAPI(title="Driving Risk Prototype API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.on_event("startup")
def on_startup():
    SQLModel.metadata.create_all(engine)


# Include all routers
from routers.drivers import router as drivers_router
from routers.dashboard import router as dashboard_router
from routers.reports import router as reports_router
from routers.settings import router as settings_router
from routers.auth import router as auth_router
from routers.events import router as events_router
from routers.devices import router as devices_router
from routers.alerts import router as alerts_router

app.include_router(drivers_router)
app.include_router(dashboard_router)
app.include_router(reports_router)
app.include_router(settings_router)
app.include_router(auth_router)
app.include_router(events_router)
app.include_router(devices_router)
app.include_router(alerts_router)

# Include users router if it exists
try:
    from routers.users import router as users_router
    app.include_router(users_router)
except ImportError:
    pass


if __name__ == "__main__":
    import uvicorn

    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)