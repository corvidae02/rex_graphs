FROM python:3.9
RUN apt-get update -y
RUN apt-get install -y python3-pip python-dev-is-python3 build-essential
COPY . /service
WORKDIR /service
RUN pip install -r requirements.txt

