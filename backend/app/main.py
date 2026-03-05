from __future__ import annotations

import os
import uuid
from dataclasses import dataclass, field
from datetime import datetime, timezone
from typing import Dict, List

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

try:
    from livekit import api as livekit_api
    from livekit.api import LiveKitAPI, ListParticipantsRequest, CreateRoomRequest
except Exception:  # pragma: no cover - optional during early setup
    livekit_api = None
    LiveKitAPI = None
    ListParticipantsRequest = None
    CreateRoomRequest = None

app = FastAPI(title="LetsTalk API", version="0.1.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ----------------------
# In-memory data models
# ----------------------

@dataclass
class Participant:
    nickname: str
    joined_at: str
    is_host: bool = False


@dataclass
class Room:
    room_id: str
    title: str
    capacity: int
    host_nickname: str
    created_at: str
    participants: Dict[str, Participant] = field(default_factory=dict)
    had_participants: bool = False

    @property
    def count(self) -> int:
        return len(self.participants)

    @property
    def is_full(self) -> bool:
        return self.count >= self.capacity

    @property
    def status(self) -> str:
        # WAITING = created but no one joined yet
        if self.count == 0 and not self.had_participants:
            return "WAITING"
        # CLOSED = everyone left after previously joining
        if self.count == 0 and self.had_participants:
            return "CLOSED"
        if self.is_full:
            return "FULL"
        return "OPEN"


ROOMS: Dict[str, Room] = {}


# ----------------------
# Request/Response models
# ----------------------

class RoomCreateRequest(BaseModel):
    title: str = Field(min_length=1, max_length=50)
    capacity: int = Field(ge=1)
    host_nickname: str = Field(min_length=1, max_length=20)


class JoinRequest(BaseModel):
    nickname: str = Field(min_length=1, max_length=20)


class LeaveRequest(BaseModel):
    nickname: str = Field(min_length=1, max_length=20)


# ----------------------
# Helpers
# ----------------------

ALLOWED_CAPACITIES = {4, 6, 8}


def now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


def ok(data):
    return {"ok": True, "data": data}


def err(code: str, message: str, status_code: int):
    raise HTTPException(status_code=status_code, detail={"code": code, "message": message})


def build_room_response(room: Room) -> dict:
    return {
        "room_id": room.room_id,
        "title": room.title,
        "capacity": room.capacity,
        "count": room.count,
        "is_full": room.is_full,
        "host_nickname": room.host_nickname,
        "created_at": room.created_at,
    }


def ensure_livekit():
    api_key = os.getenv("LIVEKIT_API_KEY")
    api_secret = os.getenv("LIVEKIT_API_SECRET")
    server_url = os.getenv("LIVEKIT_SERVER_URL")
    # Public URL used by the browser client for WebSocket/WebRTC connection.
    # Falls back to internal server_url if not explicitly set.
    public_url = os.getenv("LIVEKIT_PUBLIC_URL") or server_url

    if not (api_key and api_secret and server_url):
        err("LIVEKIT_NOT_CONFIGURED", "LiveKit env vars are missing", 500)

    if livekit_api is None:
        err("LIVEKIT_SDK_MISSING", "livekit-api not installed", 500)

    return api_key, api_secret, server_url, public_url


def _livekit_http_url(server_url: str) -> str:
    if server_url.startswith("ws://"):
        return "http://" + server_url[len("ws://"):]
    if server_url.startswith("wss://"):
        return "https://" + server_url[len("wss://"):]
    return server_url


def _ensure_livekit_http_env(server_url: str) -> None:
    os.environ.setdefault("LIVEKIT_URL", _livekit_http_url(server_url))


async def _reconcile_rooms_with_livekit() -> None:
    """Sync room participant counts with LiveKit.
    
    Rules:
    - If LiveKit is unreachable → keep all rooms as-is (never delete on error)
    - If a room had participants before and now has 0 → delete (everyone left)
    - Brand-new WAITING rooms → never touched/deleted here
    """
    if livekit_api is None or LiveKitAPI is None or ListParticipantsRequest is None:
        return

    api_key = os.getenv("LIVEKIT_API_KEY")
    api_secret = os.getenv("LIVEKIT_API_SECRET")
    server_url = os.getenv("LIVEKIT_SERVER_URL")

    if not (api_key and api_secret and server_url):
        return

    _ensure_livekit_http_env(server_url)

    try:
        async with LiveKitAPI() as lkapi:
            for room_id in list(ROOMS.keys()):
                room = ROOMS.get(room_id)
                if room is None:
                    continue
                # Skip brand-new rooms — host hasn't joined LiveKit yet
                if not room.had_participants:
                    continue
                try:
                    res = await lkapi.room.list_participants(
                        ListParticipantsRequest(room=room_id)
                    )
                    identities = [p.identity for p in getattr(res, "participants", [])]
                    room.participants = {
                        identity: Participant(
                            nickname=identity,
                            joined_at=room.participants.get(identity, Participant(identity, now_iso())).joined_at,
                            is_host=identity == room.host_nickname,
                        )
                        for identity in identities
                    }
                    # Only delete rooms where everyone has actually left
                    if room.count == 0:
                        ROOMS.pop(room_id, None)
                except Exception:
                    # LiveKit call failed for this room — keep it, don't delete
                    continue
    except Exception:
        # Entire LiveKit API session failed — keep all rooms
        return



# ----------------------
# API routes
# ----------------------

@app.get("/health")
def health():
    return ok({"status": "ok"})


@app.get("/rooms")
async def list_rooms():
    # Do NOT reconcile here — LiveKit polling can delete rooms prematurely
    # when LiveKit is unreachable. Room cleanup happens via leave_room API.
    rooms = [build_room_response(r) for r in ROOMS.values() if r.status != "CLOSED"]
    return ok(rooms)


@app.post("/rooms")
async def create_room(payload: RoomCreateRequest):
    if payload.capacity not in ALLOWED_CAPACITIES:
        err("INVALID_CAPACITY", "capacity must be one of 4, 6, 8", 400)

    room_id = f"rm_{uuid.uuid4().hex[:8]}"
    created_at = now_iso()

    room = Room(
        room_id=room_id,
        title=payload.title.strip(),
        capacity=payload.capacity,
        host_nickname=payload.host_nickname.strip(),
        created_at=created_at,
    )

    ROOMS[room_id] = room

    # Create LiveKit room upfront so join won't 404 after refresh
    api_key, api_secret, server_url, _public_url = ensure_livekit()
    _ensure_livekit_http_env(server_url)
    if LiveKitAPI is None or CreateRoomRequest is None:
        err("LIVEKIT_SDK_MISSING", "livekit-api not installed", 500)
    try:
        async with LiveKitAPI() as lkapi:
            await lkapi.room.create_room(CreateRoomRequest(name=room_id))
    except Exception:
        ROOMS.pop(room_id, None)
        err("ROOM_CREATE_FAILED", "failed to create livekit room", 500)

    return ok(build_room_response(room))


@app.post("/rooms/{room_id}/join")
def join_room(room_id: str, payload: JoinRequest):
    room = ROOMS.get(room_id)
    if room is None:
        err("ROOM_NOT_FOUND", "room does not exist", 404)

    nickname = payload.nickname.strip()

    # Allow host to always join even if room appears full (they created it)
    is_host = nickname == room.host_nickname
    if room.is_full and not is_host:
        err("ROOM_FULL", "room is full", 409)

    if nickname in room.participants:
        # Allow re-join for same nickname without incrementing count
        pass
    else:
        room.participants[nickname] = Participant(
            nickname=nickname,
            joined_at=now_iso(),
            is_host=is_host,
        )
        room.had_participants = True

    api_key, api_secret, server_url, public_url = ensure_livekit()

    token = livekit_api.AccessToken(api_key, api_secret)
    token.with_identity(nickname)
    token.with_name(nickname)
    token.with_grants(
        livekit_api.VideoGrants(
            room_join=True,
            room=room_id,
        )
    )

    return ok({
        "room_id": room_id,
        "token": token.to_jwt(),
        # public_url is the externally reachable LiveKit address for the browser client.
        # Set LIVEKIT_PUBLIC_URL env var to point to your VM's public IP (e.g. ws://34.x.x.x:7881)
        "server_url": public_url,
    })


@app.post("/rooms/{room_id}/leave")
def leave_room(room_id: str, payload: LeaveRequest):
    room = ROOMS.get(room_id)
    if room is None:
        err("ROOM_NOT_FOUND", "room does not exist", 404)

    nickname = payload.nickname.strip()
    participant = room.participants.pop(nickname, None)

    if participant is None:
        return ok({
            "room_id": room_id,
            "remaining_count": room.count,
            "room_deleted": False,
        })

    room_deleted = False

    # If host leaves or room is empty, delete the room
    if participant.is_host or room.count == 0:
        ROOMS.pop(room_id, None)
        room_deleted = True

    return ok({
        "room_id": room_id,
        "remaining_count": 0 if room_deleted else room.count,
        "room_deleted": room_deleted,
    })


@app.delete("/rooms/{room_id}")
def delete_room(room_id: str):
    if room_id in ROOMS:
        ROOMS.pop(room_id, None)
        return ok({"room_id": room_id, "deleted": True})

    err("ROOM_NOT_FOUND", "room does not exist", 404)
