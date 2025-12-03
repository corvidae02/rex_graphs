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
    # N is the order of the symmetric group our program
    # will search in
    N = int(data.get('command'))
    
    app.logger.debug(f"Executing: Search for rexes in S_{N}")
    
    if not N:
        return jsonify({"error": "No command provided"}), 400

    try:
        load('rexes.sage')
        result = str(rex_list_main(N))
        return jsonify({
            "status": "success", 
            "result": result
        })
    except Exception as e:
        app.logger.debug(f'ERROR: {e}')
        return jsonify({
            "status": "error", 
            "result": str(e)
        }), 500


@app.route('/build_graph', methods=['POST'])
def build_graph():
    data = request.json
    # N is the order of the symmetric group our program
    # will search in
    N = int(data.get('command'))
    
    app.logger.debug(f"Executing: Building rex graph for S_{N}")
    
    if not N:
        return jsonify({"status":"error",
                        "result": "No command provided"}), 400

    try:
        load('rex_graph.sage')
        result = str(rex_graph_main(N))
        return jsonify({
            "status": "success", 
            "result": result
        })
    except Exception as e:
        app.logger.debug(f'ERROR: {e}')
        return jsonify({
            "status": "error", 
            "result": str(e)
        }), 500



if __name__ == "__main__":
    # We must bind to 0.0.0.0 to be accessible outside the Docker container
    app.run(host='0.0.0.0', port=8080, debug=True)