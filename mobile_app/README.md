# \# Cyber Threat Intelligence – Mobile Application

# 

# This is the Flutter-based mobile application of the \*\*AI-Based Cyber Threat Intelligence Platform for Automated Cyber Attack Prediction and Threat Prioritization\*\*.

# 

# \## Overview

# 

# The mobile application provides an interface to access cybersecurity prediction and threat intelligence features. It communicates with the FastAPI backend to retrieve platform information and process supported requests.

# 

# \## Features

# 

# \- CSV-based cyber attack prediction.

# \- View prediction results.

# \- Display cybersecurity information.

# \- AI-powered chatbot assistance.

# \- Access threat intelligence features through a mobile interface.

# 

# \## Technology Stack

# 

# \- Flutter

# \- Dart

# \- Material UI

# \- HTTP

# \- File Picker

# \- FastAPI (Backend API)

# 

# \## Getting Started

# 

# \### 1. Install Flutter Dependencies

# 

# ```bash

# flutter pub get

# ```

# 

# \### 2. Run the Application

# 

# Connect an Android device or start an emulator, then execute:

# 

# ```bash

# flutter run

# ```

# 

# \## Backend Configuration

# 

# The mobile application requires the FastAPI backend to be running.

# 

# From the project root:

# 

# ```bash

# uvicorn src.api.main:app --reload

# ```

# 

# Backend URL for local development:

# 

# ```text

# http://127.0.0.1:8000

# ```

# 

# For Android Emulator, use the appropriate host address, such as:

# 

# ```text

# http://10.0.2.2:8000

# ```

# 

# \## Project Structure

# 

# ```text

# mobile\_app/

# ├── android/

# ├── ios/

# ├── assets/

# │   └── images/

# ├── lib/

# │   ├── main.dart

# │   ├── prediction\_page.dart

# │   └── chatbot\_widget.dart

# ├── test/

# ├── pubspec.yaml

# └── README.md

# ```

# 

# \## Important Notes

# 

# \- The application uses the backend for prediction and related platform services.

# \- Prediction requires the trained XGBoost model and selected feature configuration on the backend.

# \- The current platform analyzes uploaded CSV files and does not perform live network packet monitoring.

# 



