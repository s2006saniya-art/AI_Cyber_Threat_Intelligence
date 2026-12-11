**# AI-Based Cyber Threat Intelligence Platform for Automated Cyber Attack Prediction and Threat Prioritization**



**An AI-based cybersecurity platform that analyzes network traffic data, predicts cyber attacks using Machine Learning, and helps prioritize security threats through a web dashboard and mobile application.**



**## Project Overview**



**The platform uses the CIC-IDS2017 dataset and a trained XGBoost classification model to identify benign network traffic and different types of cyber attacks.**



**Users can upload CSV files containing network traffic records and receive prediction results with confidence scores. The platform also provides threat-related information, alert statistics, and cybersecurity assistance.**



**## Key Features**



**- \*\*Cyber Attack Prediction:\*\* Classifies network traffic using an XGBoost model.**

**- \*\*CSV Upload:\*\* Supports network traffic CSV uploads for analysis.**

**- \*\*Threat Prioritization:\*\* Provides threat scores and priority information for alerts.**

**- \*\*Reliability Analysis:\*\* Includes model confidence and reliability-related analysis.**

**- \*\*Web Dashboard:\*\* Displays alerts, attack information, and analytics.**

**- \*\*Mobile Application:\*\* Provides platform functionality through a Flutter application.**

**- \*\*AI Chatbot:\*\* Uses Google Gemini API to answer cybersecurity questions.**

**- \*\*Database Integration:\*\* Uses SQLite to store and retrieve alert records.**



**## Technology Stack**



**| Component | Technology |**

**|---|---|**

**| Programming Language | Python |**

**| Machine Learning | XGBoost, Scikit-learn |**

**| Dataset | CIC-IDS2017 |**

**| Backend | FastAPI |**

**| Web Frontend | React, Vite |**

**| Mobile Application | Flutter, Dart |**

**| Database | SQLite |**

**| AI Assistant | Google Gemini API |**

**| Data Processing | Pandas, NumPy |**



**## Machine Learning**



**The project uses the CIC-IDS2017 dataset for network traffic classification.**



**- Selected features: 71**

**- Classification categories: 15**

**- Final classification model: XGBoost**



**The model predicts benign traffic and recognized attack categories such as DDoS, DoS, PortScan, Bot, Brute Force, and other supported classes.**



**## Project Structure**



**```text**

**AI\_Cyber\_Threat\_Intelligence/**

**│**

**├── dashboard/              # React web dashboard**

**├── mobile\_app/              # Flutter mobile application**

**├── src/**

**│   ├── analysis/            # Data and threat analysis**

**│   ├── api/                 # FastAPI backend**

**│   └── models/              # Model training scripts**

**│**

**├── dataset/                 # Dataset directory**

**├── database/                # SQLite database**

**├── models/                  # Trained ML models**

**├── results/                 # Generated analysis results**

**├── requirements.txt**

**├── .gitignore**

**└── README.md**

**```**



**Large datasets, trained model files, generated results, database files, and environment secrets are excluded from this repository.**



**## Installation and Setup**



**### 1. Clone the Repository**



**```bash**

**git clone https://github.com/s2006saniya-art/AI\_Cyber\_Threat\_Intelligence.git**

**cd AI\_Cyber\_Threat\_Intelligence**

**```**



**### 2. Install Python Dependencies**



**```bash**

**pip install -r requirements.txt**

**```**



**### 3. Configure Environment Variables**



**Create a `.env` file in the project root:**



**```env**

**GEMINI\_API\_KEY=your\_gemini\_api\_key**

**GEMINI\_MODEL=gemini-3.5-flash-lite**

**```**



**Never upload your actual API key to GitHub.**



**### 4. Configure Required Model Files**



**Place the trained XGBoost model at:**



**```text**

**models/xgboost\_model.pkl**

**```**



**Place the selected feature configuration at:**



**```text**

**dataset/corrected\_split/selected\_features.json**

**```**



**These files are excluded from the repository and must be supplied separately.**



**### 5. Run the Backend**



**```bash**

**uvicorn src.api.main:app --reload**

**```**



**Backend API:**



**```text**

**http://127.0.0.1:8000**

**```**



**API documentation:**



**```text**

**http://127.0.0.1:8000/docs**

**```**



**### 6. Run the Web Dashboard**



**Open another terminal:**



**```bash**

**cd dashboard**

**npm install**

**npm run dev**

**```**



**### 7. Run the Mobile Application**



**Make sure Flutter is installed, then:**



**```bash**

**cd mobile\_app**

**flutter pub get**

**flutter run**

**```**



**## Important Limitations**



**- The current implementation analyzes uploaded CSV network traffic data.**

**- It does not perform live network packet capture or continuous network monitoring.**

**- It does not claim zero-day attack detection.**

**- External threat intelligence feed integration is not claimed.**

**- Prediction results depend on the availability of the trained model and required feature configuration.**



**## Project Purpose**



**The project aims to demonstrate how Machine Learning, cybersecurity analysis, threat prioritization, and modern application development can work together to support network security analysis.**



**## Contributors**



**Developed as a B.Tech Computer Science major project.**





