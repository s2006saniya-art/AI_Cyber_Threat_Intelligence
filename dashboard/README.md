# \# Cyber Threat Intelligence – Web Dashboard

# 

# This is the React-based web dashboard of the \*\*AI-Based Cyber Threat Intelligence Platform for Automated Cyber Attack Prediction and Threat Prioritization\*\*.

# 

# \## Overview

# 

# The dashboard provides a web interface for viewing cybersecurity alerts, network attack information, prediction results, and threat analytics.

# 

# It communicates with the FastAPI backend to retrieve platform data.

# 

# \## Features

# 

# \- View cybersecurity alerts.

# \- Display attack information and statistics.

# \- View threat priorities and alert details.

# \- Upload network traffic CSV files for attack prediction.

# \- Interact with the CyberIntel AI Assistant.

# \- View prediction and analytics information.

# 

# \## Technology Stack

# 

# \- React

# \- JavaScript

# \- Vite

# \- CSS

# \- React Markdown

# \- FastAPI (Backend API)

# 

# \## Getting Started

# 

# \### 1. Install Dependencies

# 

# ```bash

# npm install

# ```

# 

# \### 2. Start the Development Server

# 

# ```bash

# npm run dev

# ```

# 

# \### 3. Open the Dashboard

# 

# Open the local URL displayed in your terminal.

# 

# \## Backend Configuration

# 

# The dashboard requires the FastAPI backend to be running.

# 

# Start the backend from the project root:

# 

# ```bash

# uvicorn src.api.main:app --reload

# ```

# 

# Backend URL:

# 

# ```text

# http://127.0.0.1:8000

# ```

# 

# \## Project Structure

# 

# ```text

# dashboard/

# ├── public/

# ├── src/

# │   ├── assets/

# │   ├── App.jsx

# │   ├── App.css

# │   ├── ChatWidget.jsx

# │   ├── ChatWidget.css

# │   ├── index.css

# │   └── main.jsx

# ├── index.html

# ├── package.json

# └── vite.config.js

# ```

# 

# \## Note

# 

# The dashboard displays data provided by the backend. Prediction functionality depends on the trained machine learning model and its required feature configuration being available on the backend.

# 



