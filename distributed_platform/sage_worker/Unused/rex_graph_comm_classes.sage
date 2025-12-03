import ast
import json
import pickle
N = 5
with open(f'rex_graph_S{N}', 'rb') as f:
    dict_string = pickle.load(f)    
    print('file 1 read, now attempting to convert')       
    REX_GRAPH_DICT = Graph(dict_string)
    #dict_string = f.read()
    #REX_GRAPH_DICT = json.loads(dict_string)
    print('file read 1 complete')
REX_GRAPH = Graph(REX_GRAPH_DICT):
print('graph loaded')

REX_DICT = {}     #DO NOT CHANGE, initializing
with open(f'comm_classes_S{N}', 'rb') as f:
    COMM_CLASSES = pickle.load(f) 
    #COMM_CLASSES = json.loads(f.read())
print('file read 2 complete')


def identify_comm_class(rex) -> int:
    """Returns the integer key for the comm class that 'rex' belongs to
        in the dict COMM_CLASSES"""
    for i in range(len(COMM_CLASSES)):
        if rex in COMM_CLASSES[i]:
            return i
    raise Exception(f'Error, could not associate the following rex with a commutation class: \n {rex}')


def build_rex_dict():
    for rex in REX_GRAPH.vertices():
        REX_DICT[rex] = identify_comm_class(rex)

def main():
    build_rex_dict()
    comm_graph = Graph()
    for edge in REX_GRAPH.edges():
        origin_vertex = edge[1]
        origin_class = identify_comm_class(origin_vertex)
        dest_vertex = edge[0]
        dest_class = identify_comm_class(dest_vertex)
        if origin_class == dest_class:
            pass
        else:
            comm_graph.add_edge(origin_class, dest_class)
    if True:
        #color_dict = {'m': comm_graph.sinks(), 'c': comm_graph.sources()}  
        #comm_graph_undir = comm_graph.to_undirected()
        comm_graph.show(vertex_labels = False,  vertex_size=0, edge_thickness=.1, iterations = 1000000, dpi = 5000 ) #vertex_color = 'k', #vertex_colors = color_dict, 
        # comm_graph.show(method = 'js', vertex_labels=False, edge_labels=False, edge_partition=[], force_spring_layout=True,)
        #            charge=-10000, link_distance=50, link_strength=10, gravity=0.04, vertex_size=5, 
        #            (edge_thickness=1)
    if False:                    
        sinks = []
        for num in comm_graph.sinks():
            sinks.append(COMM_CLASSES[num])
        print(f'There are {len(sinks)} dictinct sinks')
        for comm_class in sinks:
            for rex in comm_class:
                print(rex)
                break
            
main()


    



