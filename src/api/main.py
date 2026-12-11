import os
import sqlite3
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from src.api.prediction import router as prediction_router
from src.api.chatbot import router as chatbot_router

# ============================================================
# PATH
# ============================================================

BASE_DIR = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "..")
)

DATABASE_PATH = os.path.join(
    BASE_DIR,
    "database",
    "cyber_threat_intelligence.db"
)


# ============================================================
# FASTAPI APPLICATION
# ============================================================

app = FastAPI(
    title="AI Cyber Threat Intelligence Platform",
    description=(
        "API for AI-based cyber attack prediction, "
        "threat scoring, reliability analysis and CTI alerts."
    ),
    version="1.0.0"
)

app.include_router(prediction_router)
app.include_router(chatbot_router)

app.add_middleware(
    CORSMiddleware,
    allow_origins=[
    "http://localhost:57216",
    "http://127.0.0.1:57216",
    "http://localhost:55703",
    "http://127.0.0.1:55703",
    "http://localhost:5173",
    "http://127.0.0.1:5173",
    "http://localhost:5174",
    "http://127.0.0.1:5174",
    "http://localhost:53886",
    "https://ai-cyber-threat-intelligence.vercel.app",
],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ============================================================
# DATABASE CONNECTION
# ============================================================

def get_connection():

    if not os.path.exists(DATABASE_PATH):
        raise HTTPException(
            status_code=500,
            detail="Cyber threat intelligence database not found."
        )

    connection = sqlite3.connect(
        DATABASE_PATH
    )

    connection.row_factory = sqlite3.Row

    return connection


# ============================================================
# ROOT
# ============================================================

@app.get("/")
def root():

    return {
        "status": "online",
        "message": "AI Cyber Threat Intelligence API is running",
        "version": "1.0.0"
    }


# ============================================================
# HEALTH CHECK
# ============================================================

@app.get("/api/health")
def health_check():

    connection = get_connection()

    try:

        cursor = connection.cursor()

        cursor.execute(
            "SELECT COUNT(*) AS count FROM alerts"
        )

        total_alerts = cursor.fetchone()["count"]

        return {
            "status": "healthy",
            "database": "connected",
            "total_alerts": total_alerts
        }

    finally:

        connection.close()


# ============================================================
# STATISTICS
# ============================================================

@app.get("/api/stats")
def get_statistics():

    connection = get_connection()

    try:

        cursor = connection.cursor()

        # Total alerts
        cursor.execute(
            "SELECT COUNT(*) AS count FROM alerts"
        )

        total_alerts = cursor.fetchone()["count"]

        # Priority distribution
        cursor.execute("""
            SELECT priority, COUNT(*) AS count
            FROM alerts
            GROUP BY priority
            ORDER BY count DESC
        """)

        priority_distribution = [
            dict(row)
            for row in cursor.fetchall()
        ]

        # Attack distribution
        cursor.execute("""
            SELECT attack_type, COUNT(*) AS count
            FROM alerts
            GROUP BY attack_type
            ORDER BY count DESC
        """)

        attack_distribution = [
            dict(row)
            for row in cursor.fetchall()
        ]

        return {
            "total_alerts": total_alerts,
            "priority_distribution": priority_distribution,
            "attack_distribution": attack_distribution
        }

    finally:

        connection.close()


# ============================================================
# GET ALERTS
# ============================================================

@app.get("/api/alerts")
def get_alerts(
    limit: int = Query(
        default=50,
        ge=1,
        le=500
    ),
    priority: str | None = None,
    attack_type: str | None = None
):

    connection = get_connection()

    try:

        cursor = connection.cursor()

        query = """
            SELECT
                alert_id,
                timestamp,
                attack_type,
                threat_score,
                priority,
                confidence_percent,
                reliability_percent,
                evidence_status,
                status,
                recommended_action
            FROM alerts
            WHERE 1=1
        """

        parameters = []

        # Priority filter
        if priority:

            query += """
                AND priority = ?
            """

            parameters.append(
                priority
            )

        # Attack filter
        if attack_type:

            query += """
                AND attack_type = ?
            """

            parameters.append(
                attack_type
            )

        query += """
            ORDER BY id DESC
            LIMIT ?
        """

        parameters.append(limit)

        cursor.execute(
            query,
            parameters
        )

        alerts = [
            dict(row)
            for row in cursor.fetchall()
        ]

        return {
            "count": len(alerts),
            "alerts": alerts
        }

    finally:

        connection.close()


# ============================================================
# GET SINGLE ALERT
# ============================================================

@app.get("/api/alerts/{alert_id}")
def get_alert(alert_id: str):

    connection = get_connection()

    try:

        cursor = connection.cursor()

        cursor.execute("""
            SELECT
                alert_id,
                timestamp,
                attack_type,
                threat_score,
                priority,
                confidence_percent,
                reliability_percent,
                evidence_status,
                status,
                recommended_action
            FROM alerts
            WHERE alert_id = ?
        """, (alert_id,))

        alert = cursor.fetchone()

        if alert is None:

            raise HTTPException(
                status_code=404,
                detail="Alert not found."
            )

        return dict(alert)

    finally:

        connection.close()


# ============================================================
# CRITICAL ALERTS
# ============================================================

@app.get("/api/critical-alerts")
def get_critical_alerts(
    limit: int = Query(
        default=50,
        ge=1,
        le=500
    )
):

    connection = get_connection()

    try:

        cursor = connection.cursor()

        cursor.execute("""
            SELECT
                alert_id,
                timestamp,
                attack_type,
                threat_score,
                priority,
                confidence_percent,
                reliability_percent,
                evidence_status,
                status,
                recommended_action
            FROM alerts
            WHERE priority = 'Critical'
            ORDER BY threat_score DESC
            LIMIT ?
        """, (limit,))

        alerts = [
            dict(row)
            for row in cursor.fetchall()
        ]

        return {
            "count": len(alerts),
            "alerts": alerts
        }

    finally:

        connection.close()


# ============================================================
# ATTACK TYPES
# ============================================================

@app.get("/api/attacks")
def get_attack_types():

    connection = get_connection()

    try:

        cursor = connection.cursor()

        cursor.execute("""
            SELECT
                attack_type,
                COUNT(*) AS count,
                ROUND(AVG(threat_score), 2)
                    AS average_threat_score,
                ROUND(AVG(confidence_percent), 2)
                    AS average_confidence,
                ROUND(AVG(reliability_percent), 2)
                    AS average_reliability
            FROM alerts
            GROUP BY attack_type
            ORDER BY count DESC
        """)

        attacks = [
            dict(row)
            for row in cursor.fetchall()
        ]

        return {
            "count": len(attacks),
            "attacks": attacks
        }

    finally:

        connection.close()