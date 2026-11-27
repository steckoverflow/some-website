import os
from contextlib import asynccontextmanager
from datetime import datetime, timedelta, timezone

from fastapi import FastAPI, Request
from google.cloud import firestore
from pydantic import BaseModel, Field, field_validator

MESSAGE_LIMIT = 50
MESSAGE_TTL = timedelta(days=7)


class MessageInput(BaseModel):
    text: str = Field(min_length=1, max_length=280)

    @field_validator("text", mode="before")
    @classmethod
    def trim_text(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value


class Message(BaseModel):
    id: str
    text: str
    created_at: datetime


def firestore_database() -> firestore.AsyncClient:
    return firestore.AsyncClient(
        project=os.getenv("FIRESTORE_PROJECT_ID") or None,
        database=os.getenv("FIRESTORE_DATABASE", "messages"),
    )


@asynccontextmanager
async def lifespan(application: FastAPI):
    application.state.firestore = firestore_database()
    yield
    await application.state.firestore.close()


app = FastAPI(title="Some Website API", lifespan=lifespan)


@app.get("/health")
async def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/messages", response_model=list[Message])
async def list_messages(request: Request) -> list[Message]:
    now = datetime.now(timezone.utc)
    query = (
        request.app.state.firestore.collection("messages")
        .order_by("created_at", direction=firestore.Query.DESCENDING)
        .limit(MESSAGE_LIMIT)
    )

    messages: list[Message] = []
    async for document in query.stream():
        data = document.to_dict()
        expires_at = data.get("expires_at")
        if expires_at and expires_at <= now:
            continue
        messages.append(
            Message(id=document.id, text=data["text"], created_at=data["created_at"])
        )
    return messages


@app.post("/messages", response_model=Message, status_code=201)
async def create_message(message: MessageInput, request: Request) -> Message:
    created_at = datetime.now(timezone.utc)
    document = request.app.state.firestore.collection("messages").document()
    await document.set(
        {
            "text": message.text,
            "created_at": created_at,
            "expires_at": created_at + MESSAGE_TTL,
        }
    )
    return Message(id=document.id, text=message.text, created_at=created_at)
