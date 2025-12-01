from flask import Flask, jsonify, request, render_template
import os
import logging
import requests
from pymongo import MongoClient

import config as config

from flask_wtf import FlaskForm
from wtforms import SelectField
from wtforms.validators import DataRequired

class CommandEntry(FlaskForm):
    # coerce=int converts the form data to an integer.
    # We use -1 as a placeholder value for the disabled option.
    n_value = SelectField(
        'Select Value for n',
        coerce=int, 
        validators=[DataRequired()],
        choices=[
            (1, '1'),
            (2, '2'),
            (3, '3'),
            (4, '4'),
            (-1, 'not viable for n > 4') 
        ]
    )
    
app = Flask(__name__)

# Configure the secret key from configuration file
CONFIG = config.configuration()
WTF_CSRF_SECRET_KEY = CONFIG.SECRET_KEY
app.secret_key = WTF_CSRF_SECRET_KEY

# Configuration from Docker Compose environment variables
MONGO_URI = os.environ.get('MONGO_URI')
SAGE_URL = os.environ.get('SAGE_URL')


# Connect to MongoDB client and initialize two databases:
#         rex_db: database containing rexes and the group to which they belong
#         graph_db: TODO
client = MongoClient(MONGO_URI)
rex_db = client.reduced_expressions
graph_db = client.rex_graphs


@app.route('/')
def home():
    app.logger.debug('entering main page')
    return "Flask is running. Connected to Mongo and SageMath containers."

@app.route("/main")
def form():
    entry = CommandEntry()
    return render_template('main_page.html', form=entry)

@app.route('/_compute_rexes')
def _compute_rexes():
    """
    Compute a list of all coset reduced expressions for the longest
    element of S_n, where the value of n is taken from an input field
    """
    app.logger.debug("Got a JSON request")
    n = request.args.get('n_value')
    app.logger.debug(f'received command: find rexes in S_{n}')
    if not n:
        return jsonify({"error": "No command provided"}), 400

    try:
        # Send command to the SageMath container
        response = requests.post(SAGE_URL, json={"command": f'{n}'})
        return jsonify(response.json())

    except Exception as e:
        app.logger.debug("Didn't receive a response from Sage")
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=True)