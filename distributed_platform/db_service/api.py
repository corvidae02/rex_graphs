from flask import Flask, jsonify, request, make_response
from flask_restful import Resource, Api, reqparse

import os
from pymongo import MongoClient

#Create database client object and connect
MONGO_URI = os.environ.get('MONGO_URI')
CLIENT = MongoClient(MONGO_URI) 
REX_DB = CLIENT.reduced_expressions


# Instantiate the app
app = Flask(__name__)
api = Api(app)

# args = reqparse.RequestParser()
# args.add_argument('top', required=False)
app.logger.debug(f'MONGO_URI is {MONGO_URI}')

class Rex_List(Resource):
    def get(self, n_value):
        """
        Read method: Find the collection in our database containing reduced expressions for S_n,
        and return a JSON representation of the rexes 
        """
        sym_gp = f'S_{n_value}'
        app.logger.debug(f'Got a request to fetch rexes for {sym_gp}')
        # Check if the collection has been created yet,
        # throw error if not:
        if sym_gp not in REX_DB.list_collection_names():
            return {'ERROR': f'rexes for {sym_gp} are not stored in database'}, 404
        app.logger.debug(f'Collection {sym_gp} exists in database, proceeding with fetch')
        
        # Since our collection exists, make a list of its contents
        # Calling .find() gives us a cursor to iterate over
        rex_collection = REX_DB[sym_gp].find()

        
        # The dictionary 'rexes' will have the structure: #
        #           keys: id of document in database      #
        #          values: the stored coset path          #
        rexes = dict()

        for document in rex_collection:
            # remove spaces for formatting (not sure 
            # why they're there in first place)
            coset_path = str(document["coset_path"]).replace(' s ', 's')
            rexes[str(document["_id"])] = coset_path
            
        return jsonify({f'Group':sym_gp, 
                        'Reduced_Expressions': rexes})
    
    def delete(self, n_value):
        """ Delete the COLLECTION containing reduced expressions in S_n
        As the list is calculated recursively, the validity of the 
        data is dependent on the values of all of the other data. With
        current functionality, we do not want to allow deletion of 
        individual rexes  """
        sym_gp = f'S_{n_value}'
        app.logger.debug(f'Got a request to delete list of rexes for {sym_gp}')
        # Check if the collection has been created yet,
        if sym_gp not in REX_DB.list_collection_names():
            # Return 204 regardless, as the resource is still gone
            return {"status": "success",
                    "result": f'Alert: rexes for {sym_gp} could not be deleted as they do not exist'}, 204
        app.logger.debug(f'Collection {sym_gp} exists in database, proceeding with deletetion')
        rex_collection = REX_DB[sym_gp].drop()
        return {"status": "success",
                "result": f'Stored rexes for {sym_gp} have been deleted'}, 204


api.add_resource(Rex_List, '/list_rexes/<string:n_value>')


# Run the application
if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5001, debug=True)
