# LetsTalk 🎙️

음성 대화방 기반 소셜 플랫폼의 웹 POC입니다. Flutter Web 프론트엔드, FastAPI 백엔드, LiveKit 실시간 음성/데이터 통신으로 구성됩니다.

---

## 주요 기능

- 🔐 닉네임 기반 로그인 (세션 유지)
- 🏠 대화방 생성 / 참여 / 나가기
- 🎤 실시간 음성 대화 (LiveKit WebRTC)
- 💬 실시간 채팅 (LiveKit Data Channel)
- 👥 참여자 목록 및 인원 수 표시

---

## 기술 스택

| 구성 | 기술 |
|------|------|
| Frontend | Flutter Web |
| Backend API | FastAPI (Python) |
| 실시간 통신 | LiveKit (WebRTC) |
| Web 서버 / Proxy | Caddy (자동 HTTPS) |
| 배포 | GCP Compute Engine + Docker Compose |

---

## 프로젝트 구조

```
.
├── Caddyfile              # Caddy 웹서버 설정 (HTTPS, 리버스 프록시)
├── docker-compose.yml     # 서비스 오케스트레이션
├── backend/               # FastAPI 백엔드
│   ├── app/
│   │   └── main.py        # API 엔드포인트 (방 생성/참여/퇴장)
│   ├── Dockerfile
│   └── requirements.txt
└── letstalk_app/          # Flutter 앱
    └── lib/
        ├── main.dart              # 앱 루트 / 화면 전환 로직
        ├── screens/
        │   ├── lobby_screen.dart  # 로비 (방 목록, 방 생성)
        │   └── voice_room_screen.dart  # 음성 대화방 (음성 + 채팅)
        ├── models/
        ├── services/              # API 클라이언트
        └── widgets/
```

---

## 로컬 개발 환경

### 사전 요구사항
- Flutter SDK
- Python 3.10+
- Docker & Docker Compose

### 백엔드 실행
```bash
cd backend
pip install -r requirements.txt
uvicorn app.main:app --reload
```

### Flutter 앱 실행 (로컬)
```bash
cd letstalk_app
flutter run -d chrome
```

---

## GCP 배포

### 환경 변수 (`docker-compose.yml`)

| 변수 | 설명 |
|------|------|
| `LIVEKIT_API_KEY` | LiveKit API 키 |
| `LIVEKIT_API_SECRET` | LiveKit API 시크릿 |
| `LIVEKIT_SERVER_URL` | 내부 LiveKit 주소 (`http://livekit:7880`) |
| `LIVEKIT_PUBLIC_URL` | 클라이언트용 LiveKit 주소 (`wss://your-domain`) |

### Flutter Web 빌드 & 배포
```bash
# 빌드
cd letstalk_app
flutter build web

# VM 업로드
gcloud compute scp --recurse \
  --project=<PROJECT_ID> --zone=<ZONE> \
  build/web <VM_NAME>:~/poc/letstalk_app/build/

# 서비스 시작
gcloud compute ssh <VM_NAME> --command="cd ~/poc && sudo docker-compose up -d"
```

### GCP 방화벽 필수 포트

| 포트 | 프로토콜 | 용도 |
|------|----------|------|
| 80 | TCP | HTTP (ACME 인증서 발급) |
| 443 | TCP | HTTPS |
| 7880 | TCP | LiveKit WebSocket 신호 |
| 7882 | UDP | WebRTC 미디어 |
| 8815 | UDP | WebRTC ICE |

---

## API 엔드포인트

| Method | Path | 설명 |
|--------|------|------|
| `GET` | `/health` | 헬스체크 |
| `GET` | `/rooms` | 활성 방 목록 조회 |
| `POST` | `/rooms` | 방 생성 |
| `POST` | `/rooms/{id}/join` | 방 참여 (LiveKit 토큰 발급) |
| `POST` | `/rooms/{id}/leave` | 방 퇴장 |

---

## 알려진 제약사항

- **HTTP 환경**: 마이크 사용 불가 (`getUserMedia`는 HTTPS 필요). HTTPS 설정 후 음성 대화 가능.
- **인메모리 상태**: 백엔드가 재시작되면 방 목록이 초기화됩니다 (DB 미연동).
