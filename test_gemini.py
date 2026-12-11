
import os
from dotenv import load_dotenv
from google import genai

load_dotenv()

api_key = os.getenv("GEMINI_API_KEY")

if not api_key:
    print("ERROR: API key not found.")
else:
    try:
        client = genai.Client(api_key=api_key)

        response = client.models.generate_content(
            model="gemini-3.5-flash-lite",
            contents=(
                "You are CyberIntel AI Assistant. "
                "Explain what a DDoS attack is in simple "
                "English and give two prevention methods."
            )
        )

        print("Gemini API connection successful!")
        print("\nCyberIntel AI Assistant:")
        print(response.text)

    except Exception as error:
        print("Gemini API connection failed.")
        print("Error:", str(error))
