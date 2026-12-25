import time
import secrets
import hashlib
from datetime import datetime, timedelta, timezone
from fastapi import Header
import os
import asyncio
import json
import base64
from io import BytesIO

from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from google import genai
from google.genai import types
from pypdf import PdfReader


load_dotenv(os.path.join(os.path.dirname(__file__), ".env"))

MODEL_NAME = "gemini-3.5-flash-lite"
LIVE_MODEL_NAME = "models/gemini-3.8-live"

app = FastAPI(title="NEXORA AI Backend")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


def get_client():
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        raise HTTPException(
            status_code=500,
            detail="Gemini API key is not configured."
        )
    return genai.Client(api_key=api_key)


def is_temporary_error(exc):
    message = str(exc).upper()
    return any(term in message for term in (
        "429",
        "503",
        "RESOURCE_EXHAUSTED",
        "UNAVAILABLE",
        "HIGH DEMAND",
        "TIMEOUT",
        "TIMED OUT",
        "DEADLINE",
    ))


def parse_json_response(response):
    raw = (response.text or "").strip()

    if raw.startswith("```"):
        raw = raw.split("\n", 1)[1]
        if raw.endswith("```"):
            raw = raw[:-3].strip()

    return json.loads(raw)


class QuizRequest(BaseModel):
    topic: str | None = None
    pdf_base64: str | None = None
    count: int = Field(default=10, ge=1, le=30)
    level: str = "Medium"


@app.get("/")
def home():
    return {"message": "NEXORA AI backend is running!"}


@app.post("/generate-quiz")
def generate_quiz(request: QuizRequest):
    if not request.topic and not request.pdf_base64:
        raise HTTPException(
            status_code=400,
            detail="Enter a topic or upload a PDF."
        )

    source_text = ""

    if request.pdf_base64:
        try:
            pdf_bytes = base64.b64decode(
                request.pdf_base64,
                validate=True
            )

            if len(pdf_bytes) > 10 * 1024 * 1024:
                raise HTTPException(
                    status_code=413,
                    detail="PDF must be smaller than 10 MB."
                )

            reader = PdfReader(BytesIO(pdf_bytes))
            source_text = "\n".join(
                page.extract_text() or "" for page in reader.pages
            )

            # Limit unnecessary input while retaining useful PDF content.
            source_text = source_text[:30000]

            if not source_text.strip():
                raise HTTPException(
                    status_code=400,
                    detail="No readable text found in this PDF. Try a text-based PDF."
                )

        except HTTPException:
            raise
        except Exception:
            raise HTTPException(
                status_code=400,
                detail="Could not read this PDF."
            )

    if source_text:
        material = (
            "Use ONLY this PDF content. Do not invent facts:\n\n"
            + source_text
        )
    else:
        material = f"Create questions about this topic: {request.topic}"

    prompt = f"""
You are NEXORA AI, an educational assessment assistant.

Create exactly {request.count} multiple-choice questions.
Difficulty: {request.level}.

Test understanding and application, not only memorization.
Each question must have exactly four options and one correct answer.
The answer must exactly match one of the four options.
Keep explanations brief.

Return a JSON array only, using this structure:
[
  {{
    "question": "Question text",
    "options": ["A", "B", "C", "D"],
    "answer": "Exact correct option",
    "explanation": "Brief explanation"
  }}
]

Study material:
{material}
"""

    try:
        client = get_client()

        response = client.models.generate_content(
            model=MODEL_NAME,
            contents=prompt,
            config={
                "temperature": 0.3,
                "max_output_tokens": 8192,
                "response_mime_type": "application/json",
            },
        )

        questions = parse_json_response(response)

        if not isinstance(questions, list) or not questions:
            raise ValueError("The response was not a question list.")

        for item in questions:
            if not isinstance(item, dict):
                raise ValueError("Invalid question format.")

            if not all(
                key in item
                for key in ("question", "options", "answer", "explanation")
            ):
                raise ValueError("A question is missing a required field.")

            if not isinstance(item["options"], list) or len(item["options"]) != 4:
                raise ValueError("A question must have four options.")

            if item["answer"] not in item["options"]:
                raise ValueError(
                    "The correct answer must match one of the options."
                )

        return {"questions": questions}

    except HTTPException:
        raise

    except Exception as exc:
        if is_temporary_error(exc):
            subject = request.topic or "the uploaded study material"

            questions = []
            for i in range(request.count):
                questions.append({
                    "question": (
                        f"Demo question {i + 1}: Which is most important "
                        f"when studying {subject}?"
                    ),
                    "options": [
                        "Understanding the main concepts",
                        "Memorizing unrelated information",
                        "Ignoring the topic",
                        "Avoiding examples",
                    ],
                    "answer": "Understanding the main concepts",
                    "explanation": (
                        "Demo question only. Gemini is temporarily unavailable. "
                        "This is not an AI-generated question about your material."
                    ),
                })

            return {
                "questions": questions,
                "demo_mode": True,
                "message": (
                    "Gemini is temporarily unavailable. These are demo questions, "
                    "not AI-generated questions about your topic."
                ),
            }

        print("Quiz generation error:", repr(exc))
        raise HTTPException(
            status_code=502,
            detail="Quiz generation failed. Please try again."
        )


class VivaRequest(BaseModel):
    topic: str = Field(min_length=1, max_length=300)
    level: str = "Medium"
    count: int = Field(default=5, ge=1, le=10)
    history: list[dict[str, str]] = Field(default_factory=list)


@app.post("/viva-turn")
def viva_turn(request: VivaRequest):
    topic = request.topic.strip()

    if not topic:
        raise HTTPException(
            status_code=400,
            detail="Enter a subject or topic."
        )

    history = request.history
    final_round = bool(history) and len(history) >= request.count

    if not history:
        prompt = f"""
You are NEXORA AI, a friendly but rigorous viva examiner.

Topic: {topic}
Difficulty: {request.level}

Ask exactly ONE clear, open-ended first viva question.
Return only this JSON object:
{{"question": "The first question"}}
"""
    else:
        latest = history[-1]
        latest_question = latest.get("question", "")
        latest_answer = latest.get("answer", "")

        previous_questions = [
            turn.get("question", "")
            for turn in history[:-1][-3:]
        ]

        prompt = f"""
You are NEXORA AI, a supportive but rigorous viva examiner.

Topic: {topic}
Difficulty: {request.level}
Total planned questions: {request.count}

Previous questions (avoid repeating them):
{json.dumps(previous_questions, ensure_ascii=False)}

Latest question:
{latest_question}

Student's latest answer:
{latest_answer}

Evaluate ONLY the latest answer for correctness, relevance,
completeness and clarity.

Give constructive, specific feedback and an integer score from 0 to 10.
The answer is typed text; do not claim to assess spoken delivery.

{"This is the final answer. Set done to true, leave question empty, and provide an overall performance summary." if final_round else "Ask exactly ONE new relevant question. Set done to false and leave summary empty."}

Return only this JSON object:
{{"feedback":"specific feedback","score":6,"question":"next question or empty string","done":{str(final_round).lower()},"summary":"overall summary or empty string"}}
"""

    try:
        client = get_client()

        response = client.models.generate_content(
            model=MODEL_NAME,
            contents=prompt,
            config={
                "temperature": 0.3,
                "max_output_tokens": 900,
                "response_mime_type": "application/json",
            },
        )

        result = parse_json_response(response)

        if not isinstance(result, dict):
            raise ValueError("Expected a JSON object.")

        if not history:
            question = str(result.get("question", "")).strip()

            if not question:
                raise ValueError("No viva question was returned.")

            return {
                "question": question,
                "feedback": "",
                "score": 0,
                "done": False,
                "summary": "",
            }

        question = str(result.get("question", "")).strip()

        if not final_round and not question:
            raise ValueError("No next question was returned.")

        try:
            score = max(0, min(10, int(result.get("score", 0))))
        except (TypeError, ValueError):
            score = 0

        return {
            "question": "" if final_round else question,
            "feedback": str(result.get("feedback", "Answer reviewed.")),
            "score": score,
            "done": final_round,
            "summary": (
                str(result.get("summary", "")) if final_round else ""
            ),
        }

    except Exception as exc:
        if is_temporary_error(exc):
            if not history:
                return {
                    "question": f"Explain the key concepts of {topic}. Give an example.",
                    "feedback": (
                        "Demo mode: Gemini is temporarily unavailable. "
                        "This is a prepared question."
                    ),
                    "score": 0,
                    "done": False,
                    "summary": "",
                }

            latest_answer = history[-1].get("answer", "").strip()
            words = latest_answer.split()
            topic_words = [
                word.lower()
                for word in topic.split()
                if len(word) > 2
            ]
            answer_lower = latest_answer.lower()
            matched = sum(
                1 for word in topic_words if word in answer_lower
            )

            score = (
                0 if not words
                else min(10, max(2, len(words) // 8 + matched * 2))
            )

            if len(words) < 5:
                feedback = (
                    "Rule-based demo evaluation: Your answer is too brief. "
                    "Add key concepts and an example."
                )
            elif matched:
                feedback = (
                    "Rule-based demo evaluation: Your answer mentions the topic. "
                    "Add more accurate details and a practical example. "
                    f"Demo score: {score}/10."
                )
            else:
                feedback = (
                    f"Rule-based demo evaluation: Expand your answer and "
                    f"connect it more clearly to {topic}. Demo score: {score}/10."
                )

            return {
                "question": (
                    "" if final_round
                    else f"Describe a real-world application of {topic}."
                ),
                "feedback": feedback,
                "score": score,
                "done": final_round,
                "summary": (
                    f"Rule-based demo completed. Approximate demo score: "
                    f"{score}/10; this is not an AI assessment."
                    if final_round else ""
                ),
            }

        print("Viva generation error:", repr(exc))
        raise HTTPException(
            status_code=502,
            detail="Viva AI is temporarily unavailable. Please try again."
        )


# ---------------------------------------------------------

# ---------------------------------------------------------
# NEXORA AI - HR INTERVIEW FEEDBACK REPORT
# Separate API; does not modify the live interview.
# ---------------------------------------------------------

class InterviewMessage(BaseModel):
    speaker: str
    text: str


class InterviewFeedbackRequest(BaseModel):
    transcript: list[InterviewMessage] = Field(
        ..., min_length=2, max_length=150
    )
    role: str = "Student / Fresher"
    goal: str = "Placement interview"


@app.post("/interview-feedback")
def interview_feedback(request: InterviewFeedbackRequest):
    conversation = [
        {
            "speaker": message.speaker[:40],
            "text": message.text.strip()[:3000],
        }
        for message in request.transcript
        if message.text.strip()
    ]

    candidate_answers = [
        message["text"]
        for message in conversation
        if message["speaker"].lower() in ("you", "candidate")
    ]

    if not candidate_answers:
        raise HTTPException(
            status_code=400,
            detail="No candidate answers were found in the transcript.",
        )

    transcript_text = "\n".join(
        f'{message["speaker"]}: {message["text"]}'
        for message in conversation
    )

    prompt = f"""
You are an experienced HR interview evaluator for students and freshers.

Analyse the following actual interview transcript.

Role: {request.role}
Interview goal: {request.goal}

TRANSCRIPT:
{transcript_text}

Evaluate ONLY the candidate's actual answers.

Give integer scores from 0 to 10 for:
1. communication
2. clarity
3. relevance
4. answer_structure
5. completeness

Scores must be fair and supported by the transcript.
Do not invent details or assume facts that are not present.
Do not claim to detect confidence, personality, accent, facial expressions,
or vocal qualities from this text transcript.
If there is insufficient evidence for a category, give a conservative score
and explain the limitation.

Return specific strengths, improvements, and a practical personalised
practice plan based on the candidate's answers.

Return ONLY this JSON object:
{{
  "overall_score": 0,
  "scores": {{
    "communication": 0,
    "clarity": 0,
    "relevance": 0,
    "answer_structure": 0,
    "completeness": 0
  }},
  "strengths": ["..."],
  "improvements": ["..."],
  "practice_plan": ["..."],
  "summary": "..."
}}
"""

    try:
        client = get_client()
        for attempt in range(3):
            try:
                response = client.models.generate_content(
                    model='gemini-3.1-flash-lite',
                    contents=prompt,
                    config={
                        "temperature": 0.2,
                        "max_output_tokens": 1600,
                        "response_mime_type": "application/json",
                    },
                )
                break
            except Exception as exc:
                temporary_error = "503" in str(exc) or "UNAVAILABLE" in str(exc)
                if not temporary_error or attempt == 2:
                    raise
                print(f"Gemini temporarily unavailable. Retrying ({attempt + 1}/2)...")
                time.sleep(2)

        result = parse_json_response(response)

        if not isinstance(result, dict):
            raise ValueError("Expected a JSON object.")

        required_scores = (
            "communication",
            "clarity",
            "relevance",
            "answer_structure",
            "completeness",
        )

        scores = result.get("scores")
        if not isinstance(scores, dict):
            raise ValueError("Feedback scores are missing.")

        validated_scores = {}
        for category in required_scores:
            score = int(scores[category])
            if not 0 <= score <= 10:
                raise ValueError("A feedback score is out of range.")
            validated_scores[category] = score

        def clean_list(key):
            value = result.get(key)
            if not isinstance(value, list):
                raise ValueError(f"Invalid {key} section.")
            return [
                str(item).strip()
                for item in value[:8]
                if str(item).strip()
            ]

        strengths = clean_list("strengths")
        improvements = clean_list("improvements")
        practice_plan = clean_list("practice_plan")
        summary = str(result.get("summary", "")).strip()

        if not summary or not strengths or not improvements:
            raise ValueError("The feedback report is incomplete.")

        overall_score = int(result.get("overall_score", 0))
        if not 0 <= overall_score <= 10:
            raise ValueError("Overall score is out of range.")

        return {
            "overall_score": overall_score,
            "scores": validated_scores,
            "strengths": strengths,
            "improvements": improvements,
            "practice_plan": practice_plan,
            "summary": summary,
            "transcript": conversation,
        }

    except HTTPException:
        raise
    except Exception as exc:
        print("Interview feedback error:", repr(exc))
        raise HTTPException(
            status_code=502,
            detail="Unable to generate the interview report. Please try again.",
        )


# NEXORA AI - LIVE HR INTERVIEW
# Separate endpoint; existing Viva and Quiz APIs are untouched.
# ---------------------------------------------------------

@app.websocket("/interview-live")
async def interview_live(websocket: WebSocket):
    await websocket.accept()

    try:
        # Flutter sends interview settings immediately after connecting.
        settings_text = await websocket.receive_text()
        settings = json.loads(settings_text)

        role = str(settings.get("role", "Student / Fresher"))[:120]
        goal = str(settings.get("goal", "Placement interview"))[:120]

        client = get_client()

        instructions = f"""
You are NEXORA AI, a professional and friendly human-style HR interviewer.

Interview context:
- Candidate profile: {role}
- Interview goal: {goal}

Conduct a realistic HR interview for a student or fresher.
Ask one question at a time.
Listen carefully and adapt follow-up questions to the candidate's actual answers.
Cover introductions, education, projects, strengths, weaknesses, teamwork,
problem-solving, goals, and basic workplace situations where appropriate.
Do not ask all questions mechanically or repeat questions.
Be warm but professional. Do not give coaching or reveal ideal answers during
the interview.
Keep the interview conversational and aim for around 6 to 8 questions.
When the candidate asks to finish, conclude politely and provide a short spoken
summary of their performance, including strengths and areas to improve.
Speak naturally in clear, understandable English.
Begin by greeting the candidate and asking them to introduce themselves.
"""

        config = types.LiveConnectConfig(
            response_modalities=[types.Modality.AUDIO],
            system_instruction=instructions,
            input_audio_transcription=types.AudioTranscriptionConfig(),
            output_audio_transcription=types.AudioTranscriptionConfig(),
        )

        async with client.aio.live.connect(
            model=LIVE_MODEL_NAME,
            config=config,
        ) as session:

            await websocket.send_json({"type": "ready"})

            # Ask the first question without waiting for microphone input.
            await session.send_realtime_input(
                text="Start the HR interview now. Greet the candidate and ask the first question."
            )

            async def forward_candidate_input():
                audio_chunk_count = 0
                while True:
                    message = await websocket.receive()

                    if message["type"] == "websocket.disconnect":
                        return

                    audio_bytes = message.get("bytes")
                    if audio_bytes:
                        audio_chunk_count += 1
                        if audio_chunk_count <= 3:
                            print(
                                f"HR interview: received microphone chunk "
                                f"{audio_chunk_count}, {len(audio_bytes)} bytes"
                            )

                        await session.send_realtime_input(
                            audio=types.Blob(
                                data=audio_bytes,
                                mime_type="audio/pcm;rate=16000",
                            )
                        )
                        continue

                    text_message = message.get("text")
                    if text_message:
                        try:
                            command = json.loads(text_message)
                        except json.JSONDecodeError:
                            continue

                        if command.get("type") == "finish":
                            await session.send_realtime_input(
                                text=(
                                    "Please conclude the interview now. "
                                    "Give the candidate a concise spoken performance "
                                    "summary with strengths and areas to improve."
                                )
                            )

            async def forward_interviewer_output():
                while True:
                    async for response in session.receive():
                        content = response.server_content
                        if content is None:
                            continue
    
                        if content.interrupted:
                            await websocket.send_json({"type": "interrupted"})
    
                        if content.input_transcription:
                            transcript = content.input_transcription.text
                            if transcript:
                                await websocket.send_json({
                                    "type": "candidate_transcription",
                                    "text": transcript,
                                })
    
                        if content.output_transcription:
                            transcript = content.output_transcription.text
                            if transcript:
                                await websocket.send_json({
                                    "type": "interviewer_transcription",
                                    "text": transcript,
                                })
    
                        if content.model_turn and content.model_turn.parts:
                            for part in content.model_turn.parts:
                                audio = part.inline_data
                                if audio and audio.data:
                                    await websocket.send_json({
                                        "type": "audio",
                                        "mime_type": audio.mime_type or "audio/pcm;rate=24000",
                                    })
                                    await websocket.send_bytes(audio.data)
    
                        if content.turn_complete:
                            await websocket.send_json({"type": "turn_complete"})
    
            sender = asyncio.create_task(forward_candidate_input())
            receiver = asyncio.create_task(forward_interviewer_output())

            done, pending = await asyncio.wait(
                [sender, receiver],
                return_when=asyncio.FIRST_COMPLETED,
            )

            for task in pending:
                task.cancel()

            await asyncio.gather(*pending, return_exceptions=True)

            for task in done:
                error = task.exception()
                if error:
                    raise error

    except WebSocketDisconnect:
        print("HR interview: Flutter client disconnected.")

    except Exception as exc:
        print("HR interview error:", repr(exc))
        try:
            await websocket.send_json({
                "type": "error",
                "message": "The live interview connection failed. Please try again.",
            })
        except Exception:
            pass

    finally:
        try:
            await websocket.close()
        except Exception:
            pass

# -------------------- LOCAL USER AUTHENTICATION --------------------

import sqlite3
from pwdlib import PasswordHash

password_hasher = PasswordHash.recommended()
USER_DB = os.path.join(os.path.dirname(__file__), "nexora_users.db")


class AuthRequest(BaseModel):
    email: str
    password: str


def initialize_user_db():
    with sqlite3.connect(USER_DB) as connection:
        connection.execute("PRAGMA foreign_keys = ON")

        connection.execute("""
            CREATE TABLE IF NOT EXISTS users (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                email TEXT UNIQUE NOT NULL,
                password_hash TEXT NOT NULL
            )
        """)

        connection.execute("""
            CREATE TABLE IF NOT EXISTS user_sessions (
                token_hash TEXT PRIMARY KEY,
                user_id INTEGER NOT NULL,
                expires_at TEXT NOT NULL,
                created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
            )
        """)

        connection.execute("""
            CREATE TABLE IF NOT EXISTS performance_results (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id INTEGER NOT NULL,
                module TEXT NOT NULL CHECK (
                    module IN ('viva', 'assessment', 'interview')
                ),
                title TEXT NOT NULL,
                score REAL NOT NULL CHECK (score >= 0 AND score <= 100),
                details_json TEXT NOT NULL DEFAULT '{}',
                created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
            )
        """)

        connection.execute("""
            CREATE INDEX IF NOT EXISTS idx_results_user_date
            ON performance_results(user_id, created_at DESC)
        """)




initialize_user_db()


@app.post("/register")
def register_user(request: AuthRequest):
    email = request.email.strip().lower()
    password = request.password

    if "@" not in email or "." not in email.split("@")[-1]:
        raise HTTPException(status_code=400, detail="Enter a valid email address.")

    if len(password) < 8:
        raise HTTPException(status_code=400, detail="Password must be at least 8 characters.")

    hashed_password = password_hasher.hash(password)

    try:
        with sqlite3.connect(USER_DB) as connection:
            connection.execute(
                "INSERT INTO users (email, password_hash) VALUES (?, ?)",
                (email, hashed_password)
            )
    except sqlite3.IntegrityError:
        raise HTTPException(status_code=409, detail="An account with this email already exists.")

    return {"success": True, "message": "Account created successfully."}


@app.post("/login")
def login_user(request: AuthRequest):
    email = request.email.strip().lower()

    with sqlite3.connect(USER_DB) as connection:
        user = connection.execute(
            "SELECT id, password_hash FROM users WHERE email = ?",
            (email,)
        ).fetchone()

        if not user or not password_hasher.verify(request.password, user[1]):
            raise HTTPException(status_code=401, detail="Invalid email or password.")

        token = secrets.token_urlsafe(32)
        token_hash = hashlib.sha256(token.encode()).hexdigest()
        expires_at = (datetime.now(timezone.utc) + timedelta(days=7)).isoformat()

        connection.execute(
            """
            INSERT INTO user_sessions (token_hash, user_id, expires_at)
            VALUES (?, ?, ?)
            """,
            (token_hash, user[0], expires_at)
        )

    return {
        "success": True,
        "message": "Login successful.",
        "token": token,
        "email": email,
        "expires_at": expires_at
    }


def get_current_user(authorization: str | None = Header(default=None)):
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Authentication required.")

    token = authorization[7:].strip()
    if not token:
        raise HTTPException(status_code=401, detail="Invalid session token.")

    token_hash = hashlib.sha256(token.encode()).hexdigest()

    with sqlite3.connect(USER_DB) as connection:
        user = connection.execute(
            """
            SELECT users.id, users.email, user_sessions.expires_at
            FROM user_sessions
            JOIN users ON users.id = user_sessions.user_id
            WHERE user_sessions.token_hash = ?
            """,
            (token_hash,)
        ).fetchone()

    if not user:
        raise HTTPException(status_code=401, detail="Invalid session token.")

    try:
        expires_at = datetime.fromisoformat(user[2])
    except ValueError:
        raise HTTPException(status_code=401, detail="Invalid session expiry.")

    if expires_at <= datetime.now(timezone.utc):
        raise HTTPException(status_code=401, detail="Session expired. Please log in again.")

    return {"user_id": user[0], "email": user[1]}


class PerformanceResultRequest(BaseModel):
    module: str
    title: str = Field(min_length=1, max_length=200)
    score: float = Field(ge=0, le=100)
    details: dict = Field(default_factory=dict)


@app.post("/results")
def save_performance_result(
    request: PerformanceResultRequest,
    authorization: str | None = Header(default=None)
):
    user = get_current_user(authorization)

    if request.module not in ("viva", "assessment", "interview"):
        raise HTTPException(status_code=400, detail="Invalid result module.")

    title = request.title.strip()
    if not title:
        raise HTTPException(status_code=400, detail="Result title cannot be empty.")

    with sqlite3.connect(USER_DB) as connection:
        cursor = connection.execute(
            """
            INSERT INTO performance_results
                (user_id, module, title, score, details_json)
            VALUES (?, ?, ?, ?, ?)
            """,
            (
                user["user_id"],
                request.module,
                title,
                request.score,
                json.dumps(request.details, ensure_ascii=False)
            )
        )
        result_id = cursor.lastrowid

    return {"success": True, "message": "Result saved.", "id": result_id}


@app.get("/results")
def get_performance_results(
    authorization: str | None = Header(default=None)
):
    user = get_current_user(authorization)

    with sqlite3.connect(USER_DB) as connection:
        connection.row_factory = sqlite3.Row
        rows = connection.execute(
            """
            SELECT id, module, title, score, details_json, created_at
            FROM performance_results
            WHERE user_id = ?
            ORDER BY created_at DESC, id DESC
            """,
            (user["user_id"],)
        ).fetchall()

    results = []
    for row in rows:
        results.append({
            "id": row["id"],
            "module": row["module"],
            "title": row["title"],
            "score": row["score"],
            "details": json.loads(row["details_json"]),
            "created_at": row["created_at"]
        })

    return {"success": True, "results": results}


# ------------------------------------------------------------------
