
import os
import sqlite3

from dotenv import load_dotenv
from google import genai
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field


# ============================================================
# ENVIRONMENT CONFIGURATION
# ============================================================

BASE_DIR = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "..")
)

load_dotenv(os.path.join(BASE_DIR, ".env"))

DATABASE_PATH = os.path.join(
    BASE_DIR,
    "database",
    "cyber_threat_intelligence.db"
)

GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")
GEMINI_MODEL = os.getenv(
    "GEMINI_MODEL",
    "gemini-3.5-flash-lite"
)

router = APIRouter()


# ============================================================
# CHAT REQUEST MODEL
# ============================================================

class ChatRequest(BaseModel):
    message: str = Field(
        min_length=1,
        max_length=500
    )


# ============================================================
# CYBERSECURITY KNOWLEDGE BASE
# ============================================================

KNOWLEDGE_BASE = {

    "ddos": {
        "name": "DDoS Attack",
        "description": (
            "A Distributed Denial of Service attack floods "
            "a server or network with excessive traffic."
        ),
        "recommendation": (
            "Use traffic filtering, rate limiting, DDoS "
            "protection services and continuous monitoring."
        )
    },

    "dos": {
        "name": "Denial of Service Attack",
        "description": (
            "A DoS attack attempts to make a system or "
            "network service unavailable."
        ),
        "recommendation": (
            "Monitor unusual traffic, configure firewalls "
            "and apply rate limiting."
        )
    },

    "portscan": {
        "name": "Port Scanning",
        "description": (
            "Port scanning identifies open ports and "
            "available services on a target system."
        ),
        "recommendation": (
            "Close unnecessary ports, restrict network "
            "access and monitor repeated connection attempts."
        )
    },

    "brute": {
        "name": "Brute Force Attack",
        "description": (
            "A brute force attack repeatedly tries password "
            "combinations to gain unauthorized access."
        ),
        "recommendation": (
            "Use strong passwords, multi-factor authentication "
            "and account lockout policies."
        )
    },

    "sql injection": {
        "name": "SQL Injection",
        "description": (
            "SQL Injection uses malicious SQL input to "
            "manipulate database queries."
        ),
        "recommendation": (
            "Use parameterized queries, input validation "
            "and least-privilege database permissions."
        )
    },

    "xss": {
        "name": "Cross-Site Scripting (XSS)",
        "description": (
            "XSS occurs when malicious scripts are injected "
            "into web pages viewed by other users."
        ),
        "recommendation": (
            "Apply output encoding, input validation "
            "and a suitable Content Security Policy."
        )
    },

    "bot": {
        "name": "Bot Attack",
        "description": (
            "Malicious automated programs can generate "
            "harmful network requests or perform scanning."
        ),
        "recommendation": (
            "Monitor automated traffic, apply rate limiting "
            "and block confirmed malicious sources."
        )
    },

    "infiltration": {
        "name": "Network Infiltration",
        "description": (
            "Network infiltration refers to unauthorized "
            "access to a system or network."
        ),
        "recommendation": (
            "Investigate suspicious connections, review logs "
            "and isolate compromised systems when necessary."
        )
    },

    "heartbleed": {
        "name": "Heartbleed",
        "description": (
            "Heartbleed is a vulnerability in certain "
            "versions of OpenSSL that could expose memory data."
        ),
        "recommendation": (
            "Update vulnerable OpenSSL versions, replace "
            "affected certificates and review exposed credentials."
        )
    }
}


# ============================================================
# DATABASE CONNECTION
# ============================================================

def get_chat_connection():

    if not os.path.exists(DATABASE_PATH):
        raise HTTPException(
            status_code=500,
            detail="Threat intelligence database not found."
        )

    connection = sqlite3.connect(DATABASE_PATH)
    connection.row_factory = sqlite3.Row

    return connection


# ============================================================
# DATABASE-BASED ANSWERS
# ============================================================

def get_database_answer(message):

    question = message.lower()

    total_keywords = [
        "total alert",
        "how many alert",
        "number of alert",
        "alert count"
    ]

    attack_keywords = [
        "attack type",
        "types of attack",
        "most common attack",
        "attack distribution",
        "top attack"
    ]

    priority_keywords = [
        "how many",
        "number of",
        "count",
        "total",
        "alerts"
    ]

    is_total_question = any(
        keyword in question for keyword in total_keywords
    )

    is_attack_question = any(
        keyword in question for keyword in attack_keywords
    )

    is_priority_question = (
        any(keyword in question for keyword in priority_keywords)
        and any(
            word in question
            for word in ["critical", "high"]
        )
    )

    if not (
        is_total_question
        or is_attack_question
        or is_priority_question
    ):
        return None

    connection = get_chat_connection()

    try:

        cursor = connection.cursor()

        if is_total_question:

            cursor.execute(
                "SELECT COUNT(*) AS total FROM alerts"
            )

            total = cursor.fetchone()["total"]

            return (
                f"Our threat intelligence database currently "
                f"contains {total:,} alert records."
            )

        if is_priority_question:

            if "critical" in question:
                priority = "Critical"
            else:
                priority = "High"

            cursor.execute("""
                SELECT COUNT(*) AS total
                FROM alerts
                WHERE priority = ?
            """, (priority,))

            total = cursor.fetchone()["total"]

            return (
                f"There are {total:,} {priority} priority "
                f"alerts in the database."
            )

        if is_attack_question:

            cursor.execute("""
                SELECT attack_type, COUNT(*) AS total
                FROM alerts
                GROUP BY attack_type
                ORDER BY total DESC
                LIMIT 5
            """)

            rows = cursor.fetchall()

            if not rows:
                return "No attack records are currently available."

            result = [
                f"{row['attack_type']}: {row['total']:,}"
                for row in rows
            ]

            return (
                "Top attack types in the database:\n"
                + "\n".join(result)
            )

    finally:
        connection.close()

    return None


# ============================================================
# KNOWLEDGE BASE CONTEXT
# ============================================================

def get_knowledge_context():

    information = []

    for item in KNOWLEDGE_BASE.values():

        information.append(
            f"Attack: {item['name']}\n"
            f"Description: {item['description']}\n"
            f"Recommended action: {item['recommendation']}"
        )

    return "\n\n".join(information)


# ============================================================
# GEMINI AI RESPONSE
# ============================================================

def generate_gemini_response(message):

    if not GEMINI_API_KEY:
        raise RuntimeError(
            "Gemini API key is not configured."
        )

    client = genai.Client(
        api_key=GEMINI_API_KEY
    )


    system_instructions = """
You are CyberIntel AI Assistant, the official AI assistant
of the project:

"AI-Based Cyber Threat Intelligence Platform for Automated
Cyber Attack Prediction and Threat"

You must understand and explain the ACTUAL project described
below. Do not describe a generic cybersecurity platform when
the user asks about our project.

============================================================
ACTUAL PROJECT INFORMATION
============================================================

PROJECT OVERVIEW:

This project is an AI-based cybersecurity platform that
analyzes network traffic records from uploaded CSV files
and classifies network activities into benign or attack
categories using a trained XGBoost machine learning model.

The project uses the CIC-IDS2017 dataset.

ACTUAL TECHNOLOGIES:

1. Dataset: CIC-IDS2017
2. Programming Language: Python
3. Machine Learning: XGBoost
4. Backend: FastAPI
5. Database: SQLite
6. Web Dashboard: React
7. Mobile Application: Flutter
8. AI Assistant: Google Gemini API

DATASET AND PREPROCESSING:

- CIC-IDS2017 is used for network traffic data.
- Data preprocessing includes cleaning column names,
  handling missing values and removing duplicate records.
- Feature selection is performed.
- The model uses 71 selected features.
- The classification model supports 15 classes.

MACHINE LEARNING MODEL:

- XGBoost is the machine learning classifier used in
  the project.
- It analyzes the input network traffic features.
- It predicts the corresponding traffic category,
  such as BENIGN or a recognized attack class.
- Prediction results can include confidence and
  threat-related information where available.

ACTUAL WORKFLOW:

1. The user uploads a network traffic CSV file.
2. The backend receives the uploaded file.
3. The input data is processed using the required
   preprocessing and feature format.
4. The trained XGBoost model analyzes the selected
   network traffic features.
5. The model generates traffic classification predictions.
6. Prediction and alert information is handled by
   the backend.
7. Alert records and related information are stored
   in or retrieved from the SQLite database.
8. The React dashboard and Flutter application provide
   interfaces to view predictions, alerts and analytics.

BACKEND:

- FastAPI provides the backend API.
- It handles prediction requests and dashboard data.
- SQLite stores alert records.
- The backend provides endpoints for health checks,
  statistics, alerts, critical alerts, attack information
  and CSV prediction.

FRONTEND:

- React provides the web-based dashboard.
- Flutter provides the mobile application.
- Both interfaces help users access cybersecurity
  analysis and platform information.

DATABASE:

The SQLite database contains alert records and fields
such as attack type, threat score, priority, confidence,
reliability, evidence status and recommended action.

AI CHATBOT:

- Google Gemini API powers the AI assistant.
- The assistant explains cybersecurity concepts.
- It answers questions about attacks and defensive
  recommendations.
- It can retrieve supported alert statistics from
  the platform database.

IMPORTANT PROJECT LIMITATIONS:

- The current project analyzes uploaded CSV network
  traffic data.
- It does NOT capture live network packets.
- It does NOT continuously monitor a real network.
- Do NOT claim that the project performs live monitoring.
- Do NOT claim that it detects zero-day attacks.
- Do NOT claim that external threat intelligence feeds
  are integrated unless specifically confirmed.
- Do NOT invent implemented features.
- Do NOT invent model accuracy or performance metrics.
- Database alert statistics must be described as stored
  database records, not automatically as live alerts.

============================================================
HOW TO ANSWER PROJECT QUESTIONS
============================================================

When asked "How does our project work?", explain the
actual workflow in this order:

1. CIC-IDS2017 dataset
2. Data preprocessing
3. Selection of 71 features
4. XGBoost classification
5. Attack prediction
6. FastAPI backend
7. SQLite alert database
8. React dashboard and Flutter application

Explain the role of each component in simple language.

When asked "Which model do we use?", answer XGBoost.

When asked "Which dataset do we use?", answer CIC-IDS2017.

When asked "Does it monitor live traffic?", clearly
answer that the current implementation uses uploaded
CSV files and does not perform live packet monitoring.

When asked about project architecture, distinguish
between the frontend, backend, machine learning model,
database and AI assistant.

============================================================
GENERAL RESPONSE RULES
============================================================

- Give accurate, clear and structured answers.
- Use simple English suitable for B.Tech students.
- Explain technical terms when necessary.
- Prefer headings, numbered steps and bullet points.
- Give project-specific answers when questions concern
  our platform.
- Never invent alert counts, prediction results or
  database statistics.
- Never claim access to information that is unavailable.
- Give defensive cybersecurity recommendations.
- Do not provide instructions for unauthorized attacks.
- Keep answers professional and suitable for a
  college project demonstration and viva.

Use this cybersecurity knowledge base as additional
reference:

""" + get_knowledge_context()


    prompt = (
        system_instructions
        + "\n\nUser question:\n"
        + message
    )

    response = client.models.generate_content(
        model=GEMINI_MODEL,
        contents=prompt
    )

    if not response.text:
        raise RuntimeError(
            "Gemini returned an empty response."
        )

    return response.text.strip()


# ============================================================
# FALLBACK RESPONSE
# ============================================================

def get_fallback_answer(message):

    question = message.lower()

    for keyword, information in KNOWLEDGE_BASE.items():

        if keyword in question:

            return (
                f"{information['name']}\n\n"
                f"What it means: "
                f"{information['description']}\n\n"
                f"Recommended action: "
                f"{information['recommendation']}"
            )

    return (
        "Sorry, the AI assistant is temporarily unavailable. "
        "Please try again later. You can ask about DDoS, "
        "DoS, PortScan, Brute Force, SQL Injection, XSS "
        "or other cybersecurity topics."
    )




# ============================================================
# FAST LOCAL ANSWERS (NO GEMINI API CALL)
# ============================================================

def get_fast_knowledge_answer(message):
    """
    Answer common attack questions directly from the existing
    cybersecurity knowledge base. This avoids waiting for Gemini
    for basic questions while preserving the original AI workflow.
    """
    question = message.lower()

    # Check specific attack names before general terms.
    keyword_map = [
        ("sql injection", "sql injection"),
        ("heartbleed", "heartbleed"),
        ("portscan", "portscan"),
        ("port scan", "portscan"),
        ("cross-site scripting", "xss"),
        ("xss", "xss"),
        ("ddos", "ddos"),
        ("distributed denial", "ddos"),
        ("brute force", "brute"),
        ("infiltration", "infiltration"),
        ("bot attack", "bot"),
        ("bot", "bot"),
        ("denial of service", "dos"),
        ("dos attack", "dos"),
    ]

    for keyword, knowledge_key in keyword_map:
        if keyword in question:
            information = KNOWLEDGE_BASE[knowledge_key]
            return (
                f"{information['name']}\n\n"
                f"What it means: {information['description']}\n\n"
                f"Recommended action: {information['recommendation']}"
            )

    return None


# ============================================================
# CHATBOT ENDPOINT
# ============================================================

@router.post("/api/chat")
def chat_with_assistant(request: ChatRequest):

    message = request.message.strip()

    if not message:
        raise HTTPException(
            status_code=400,
            detail="Please enter a message."
        )

    # First: Answer common cybersecurity questions locally.
    # These responses do not call Gemini, so they return much faster.
    fast_answer = get_fast_knowledge_answer(message)

    if fast_answer:
        return {
            "reply": fast_answer,
            "source": "knowledge_base"
        }

    # Second: Answer actual database questions
    try:

        database_answer = get_database_answer(message)

        if database_answer:
            return {
                "reply": database_answer,
                "source": "database"
            }

    except Exception:

        return {
            "reply": (
                "I could not retrieve the requested "
                "database information. Please try again."
            ),
            "source": "database_error"
        }

    # Third: Generate AI response for questions not handled above
    try:

        reply = generate_gemini_response(message)

        return {
            "reply": reply,
            "source": "gemini"
        }

    except Exception:

        return {
            "reply": get_fallback_answer(message),
            "source": "fallback"
        }
