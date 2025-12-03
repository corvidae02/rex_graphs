from flask import Flask, jsonify, request, render_template
import os
import json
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
        'Select Value for n:  ',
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
API_URL = os.environ.get('API_URL')

# Connect to MongoDB client and initialize two databases:
#         rex_db: database containing rexes and the group to which they belong
#         graph_db: TODO
client = MongoClient(MONGO_URI)
rex_db = client.reduced_expressions
rex_graph_db = client.reduced_expression_graphs

# Error handlers
@app.errorhandler(404)
def not_found(e):
  return render_template("404.html"), 404

@app.errorhandler(500)
def internal_server_error(e):
    return render_template("500.html"), 500

@app.route('/')
@app.route("/main")
def form():
    entry = CommandEntry()
    app.logger.debug('entering main page')
    return render_template('main_page.html', form=entry), 200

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
        response = requests.post(SAGE_URL + '/compute', json={"command": f'{n}'})
        return jsonify(response.json())
    except Exception as e:
        app.logger.debug("Didn't receive a response from Sage")
        return jsonify({"error": str(e)}), 500

@app.route('/_list_rexes')
def _list_rexes():
    """Provide a JSON list of rexes stored in database"""
    app.logger.debug("Got a JSON request")
    n = request.args.get('n_value')
    app.logger.debug(f'received command: list rexes in S_{n}')
    if not n:
        return jsonify({"error": "No command provided"}), 400
    try:
        response = requests.get(API_URL+f'list_rexes/{n}')
        data = response.json()
        group = data['Group']
        rex_data = data['Reduced_Expressions']
        rexes = []
        for rex_id in rex_data:
            # Add the rex's coset path to our
            # list, but ignore the database item id
            rexes.append(rex_data[rex_id])
        return jsonify({"status": "success",
                        "group": group,
                        "coset_paths": rexes}), 200
    except Exception as e:
        return {"error": str(e)}, 500 


@app.route('/_delete_rexes')
def _delete_rexes():
    n = request.args.get('n_value')
    app.logger.debug(f'received command: delete saved rexes in S_{n}')
    try:
        requests.delete(API_URL+f'list_rexes/{n}')
        return {"status" : "success",
                "result" : f'Deleted stored rexes for S_{n}'}
    except Exception as e:
        return {"error": str(e)}, 500

    
@app.route('/_build_rex_graph')
def _build_rex_graph():
    """
    Compute a list of all coset reduced expressions for the longest
    element of S_n, where the value of n is taken from an input field
    """
    app.logger.debug("Got a JSON request")
    n = request.args.get('n_value')
    if not n:
        return jsonify({"error": "No command provided"}), 400
    app.logger.debug(f'received command: build rex graph for S_{n}')
    try:
        # Send command to the SageMath container
        response = requests.post(SAGE_URL + '/build_graph', json={"command": f'{n}'})
        return jsonify(response.json())
    except Exception as e:
        app.logger.debug("Didn't receive a response from Sage")
        return jsonify({"error": str(e)}), 500

@app.route('/_get_graph_data')
def _get_graph_data(): 
    n = request.args.get('n_value')
    if not n:
        return jsonify({"error": "No command provided"}), 400
    app.logger.debug(f'received command: get rex graph for S_{n}')
    try:
        # Send command to the database container
        response = rex_graph_db.full.find_one({"group": f'S_{n}_graph'})
        if response is None:
            app.logger.debug("No stored graph found")
            raise Exception('No stored graph found')
        return jsonify(response['data'])  
    except Exception as e:
        app.logger.debug("Couldn't connect to database")
        return jsonify({"error": str(e)}), 500 

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=True)