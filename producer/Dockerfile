FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

COPY send_events.py .

CMD ["python", "-u", "send_events.py"]