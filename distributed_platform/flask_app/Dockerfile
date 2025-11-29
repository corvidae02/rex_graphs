#LABEL maintainer="Raven Biskup ravenb@uoregon.edu"
FROM python:3.9
RUN apt-get update -y
RUN apt-get install -y python3-pip python-dev-is-python3 build-essential
COPY . /app
WORKDIR /app
RUN pip install -r requirements.txt
