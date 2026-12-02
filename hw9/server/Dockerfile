FROM python:3.12-slim

ENV BUCKET_NAME="jasont63-nta"
ENV OBJECT_PREFIX="html-files-gcs"
ENV TOPIC_ID="forbidden-country-events"
ENV PROJECT_ID="firstproject-508221"
ENV PORT="8080"

WORKDIR /server

COPY requirements.txt .
RUN pip install -r requirements.txt

COPY server.py .
CMD ["python","server.py"]