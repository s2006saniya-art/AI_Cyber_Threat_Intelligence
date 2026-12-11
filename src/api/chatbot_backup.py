
import os
import sqlite3

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field


# ============================================================
# DATABASE CONFIGURATION
# ============================================================

BASE_DIR = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "..")
)

DATABASE_PATH = os.path.join(
    BASE_DIR,
    "database",
    "cyber_threat_intelligence.db"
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
# CYBERSECURITY KNOWLEDGE BASE
# ============================================================

KNOWLEDGE_BASE = {

    "ddos": {
        "name": "DDoS Attack",
        "description": (
            "A Distributed Denial of Service (DDoS) attack "
            "floods a server or network with excessive traffic "
            "to make its services unavailable."
        ),
        "recommendation": (
            "Use traffic filtering, rate limiting, DDoS "
            "protection services and continuous network monitoring."
        )
    },

    "dos": {
        "name": "Denial of Service Attack",
        "description": (
            "A Denial of Service (DoS) attack attempts to "
            "make a system or network service unavailable "
            "by overwhelming its resources."
        ),
        "recommendation": (
            "Monitor unusual traffic, configure firewalls "
            "and apply rate limiting."
        )
    },

    "portscan": {
        "name": "Port Scanning",
        "description": (
            "Port scanning is a technique used to identify "
            "open ports and available services on a target system."
        ),
        "recommendation": (
            "Close unnecessary ports, restrict network access "
            "and monitor repeated connection attempts."
        )
    },

    "brute": {
        "name": "Brute Force Attack",
        "description": (
            "A brute force attack repeatedly tries different "
            "password combinations to gain unauthorized access."
        ),
        "recommendation": (
            "Use strong passwords, multi-factor authentication, "
            "account lockout policies and login rate limiting."
        )
    },

    "sql injection": {
        "name": "SQL Injection",
        "description": (
            "SQL Injection is an attack in which malicious SQL "
            "input is used to manipulate database queries."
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
            "A bot is an automated program that can generate "
            "network requests. Malicious bots may perform "
            "scanning, spam or other harmful activities."
        ),
        "recommendation": (
            "Monitor automated traffic patterns, apply rate "
            "limiting and block confirmed malicious sources."
        )
    },

    "infiltration": {
        "name": "Network Infiltration",
        "description": (
            "Network infiltration refers to unauthorized "
            "access to a system or network."
        ),
        "recommendation": (
            "Investigate suspicious connections, review access "
            "logs and isolate compromised systems when necessary."
        )
    },

    "heartbleed": {
        "name": "Heartbleed",
        "description": (
            "Heartbleed is a vulnerability in certain versions "
            "of OpenSSL that could expose sensitive memory data."
        ),
        "recommendation": (
            "Update vulnerable OpenSSL versions, replace affected "
            "certificates and review potentially exposed credentials."
        )
    }
}


# ============================================================
# DATABASE-BASED ANSWERS
# ============================================================

def get_database_answer(message):

    connection = get_chat_connection()

    try:

        cursor = connection.cursor()
        question = message.lower()

        if any(word in question for word in [
            "total alert",
            "how many alert",
            "number of alert",
            "alert count"
        ]):

            cursor.execute(
                "SELECT COUNT(*) AS total FROM alerts"
            )

            total = cursor.fetchone()["total"]

            return (
                f"Our threat intelligence database currently "
                f"contains {total:,} alert records."
            )

        if "critical" in question:

            cursor.execute("""
                SELECT COUNT(*) AS total
                FROM alerts
                WHERE priority = 'Critical'
            """)

            total = cursor.fetchone()["total"]

            return (
                f"There are {total:,} Critical priority alerts "
                f"in the database."
            )

        if "high" in question:

            cursor.execute("""
                SELECT COUNT(*) AS total
                FROM alerts
                WHERE priority = 'High'
            """)

            total = cursor.fetchone()["total"]

            return (
                f"There are {total:,} High priority alerts "
                f"in the database."
            )

        if any(word in question for word in [
            "attack type",
            "types of attack",
            "most common attack",
            "attack distribution",
            "top attack"
        ]):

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

        return None

    finally:
        connection.close()


# ============================================================
# CHATBOT ENDPOINT
# ============================================================

@router.post("/api/chat")
def chat_with_assistant(request: ChatRequest):

    message = request.message.strip()
    question = message.lower()

    if not message:
        raise HTTPException(
            status_code=400,
            detail="Please enter a message."
        )

    # Greeting
    if question in ["hi", "hello", "hey", "good morning",
                    "good afternoon", "good evening"]:

        return {
            "reply": (
                "Hello! I am CyberIntel AI Assistant. "
                "I can explain cyber attacks, provide security "
                "recommendations and answer questions about "
                "your platform's alert database."
            )
        }

    # Database-related questions
    database_answer = get_database_answer(message)

    if database_answer:
        return {"reply": database_answer}

    # Cybersecurity knowledge base
    for keyword, information in KNOWLEDGE_BASE.items():

        if keyword in question:

            return {
                "reply": (
                    f"{information['name']}\n\n"
                    f"What it means: "
                    f"{information['description']}\n\n"
                    f"Recommended action: "
                    f"{information['recommendation']}"
                )
            }

    # Platform-related questions
    if any(word in question for word in [
        "what can you do",
        "your features",
        "help",
        "what do you do"
    ]):

        return {
            "reply": (
                "I can help you with:\n"
                "1. Cyberattack explanations\n"
                "2. Security recommendations\n"
                "3. Total and Critical alert counts\n"
                "4. Attack distribution from the database\n"
                "5. Basic cybersecurity concepts"
            )
        }

    return {
        "reply": (
            "I could not find a suitable answer in my current "
            "knowledge base. Try asking about DDoS, DoS, "
            "PortScan, Brute Force, SQL Injection, XSS, "
            "Heartbleed or your platform's alert statistics."
        )
    }
