#!/usr/bin/env sage -python
from sage.all import *


from flask import Flask, request, jsonify
import logging
app = Flask(__name__)

@app.route('/')
def home():
    return jsonify({
            "status": "success"
        })

@app.route('/compute', methods=['POST'])
def compute():
    data = request.json
    cmd = data.get('command')
    
    app.logger.debug(f"Executing Sage Command: {cmd}")
    
    if not cmd:
        return jsonify({"error": "No command provided"}), 400

    try:
        # sage_eval parses and executes the math string
        # e.g. "factor(200)" -> "2^3 * 5^2"
        # WARNING: In production, you must sanitize 'cmd' to prevent code injection.
        result = str(sage_eval(cmd))
        
        return jsonify({
            "status": "success", 
            "result": result
        })
        
    except Exception as e:
        return jsonify({
            "status": "error", 
            "result": str(e)
        }), 500

if __name__ == "__main__":
    # We must bind to 0.0.0.0 to be accessible outside the Docker container
    app.run(host='0.0.0.0', port=8080, debug=True)