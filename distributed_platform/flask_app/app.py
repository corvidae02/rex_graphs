from flask import Flask, jsonify, request, render_template
import os
import logging
import requests
from pymongo import MongoClient

from flask_wtf import FlaskForm
from wtforms import StringField
from wtforms.validators import DataRequired


class CommandEntry(FlaskForm):
    command = StringField('enter command', validators=[DataRequired()])


app = Flask(__name__)

WTF_CSRF_SECRET_KEY = 'a random string (totally secret)'
app.secret_key = WTF_CSRF_SECRET_KEY

# Configuration from Docker Compose environment variables
MONGO_URI = os.environ.get('MONGO_URI')
SAGE_URL = os.environ.get('SAGE_URL')

# Connect to MongoDB
client = MongoClient(MONGO_URI)
db = client.get_default_database()
history_col = db.calculations

@app.route('/')
def home():
    app.logger.debug('entering main page')
    return "Flask is running. Connected to Mongo and SageMath containers."

@app.route("/form")
def form():
    entry = CommandEntry()
    return render_template('submit.html', form=entry)

@app.route('/_compute', methods=['POST'])
def compute():
    """
    Receives a math string (e.g. "factor(100)"), sends it to Sage,
    stores result in Mongo, and returns it.
    """
    command = request.form['command']
    app.logger.debug(f'received command: {command}')
    if not command:
        return jsonify({"error": "No command provided"}), 400

    try:
        # Send command to the SageMath container
        response = requests.post(SAGE_URL, json={"command": command})
        result = response.json().get('result')
        app.logger.debug(f'Got response from Sage: {result}')
        # 2. Store in MongoDB
        record = {"command": command, "result": result}
        history_col.insert_one(record)

        # 3. Return to user
        return str(result)
        return jsonify({
            "status": "success",
            "mongo_id": str(record['_id']),
            "sage_result": result
        })

    except Exception as e:
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=True)