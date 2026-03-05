FROM python:3.11-slim

WORKDIR /app

# Install dependencies required for the FastAPI backend
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy the source code
COPY app/ ./app/

# Set env vars
ENV PYTHONPATH=/app
ENV PORT=8000

# Start Uvicorn
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
