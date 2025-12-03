"""
Raven Biskup, William Doerr
University of Oregon
Undergraduate Summer Research, 2024

This script generates the coset rex graph for w_0 in S_N
"""

import pickle     #For saving and loading large objects
import json
from pymongo import MongoClient


import networkx as nx
from networkx.readwrite import json_graph

REFL_DICT = dict() 

"""
----------------------------------------------------------------------------------
Function definitions:
"""


def elt_sign(elt):
    """Returns the '+' for an expression like '+s3',
    or the same with '-'
    """
    return elt[0]

def simple_reflection(i, n_val):
    return SymmetricGroup(n_val)(f'({i}, {i+1})')
    
def get_refl_symbol(refl):
    """Returns symbols as a string for a simple reflection.
    ie, (1, 2) ---> 's1'
    """
    return REFL_DICT[refl]

def rel_longest(H, n_val):
        """Returns the longest element from a subgroup H"""
        G = SymmetricGroup(n_val)
        li = H.list()
        longest = H(li[0])
        length = G(longest).length()
        for elt in li:
                if G(elt).length() > length:
                        longest = G(elt)
                        length = G(elt).length()
        return longest 


def switchback(J, s, t, n_val):
    """Applies switchback relation on
        [J +s -t]"""
    #print('Starting switchback function')
    w_J = rel_longest(J, n_val)     
    Js_gens = list(J.gens())
    Js_gens.append(s)
    Js = PermutationGroup(Js_gens)
    w_Js = rel_longest(Js, n_val)
    u_negative = w_Js * t * w_Js
    if u_negative == s:
        return None    #No switchback can be applied, so terminate function
    u_1 = w_J * u_negative * w_J
    if u_1 == t:     #Commuting SB
        return (f'-{get_refl_symbol(t)}', f'+{get_refl_symbol(s)}')
    else:     #Non-commuting SB
        return (f'-{get_refl_symbol(u_1)}', 
                f'+{get_refl_symbol(s)}', 
                f'-{get_refl_symbol(t)}', 
                f'+{get_refl_symbol(u_1)}')

def find_switchback(rex):
    """Identifies indices where switchbacks may be applied"""
    found_idx = []
    for i in range (1, len(rex) - 1):     #Starting at 1 to omit '0' at beginning of rex
        if elt_sign(rex[i]) == '+' and elt_sign(rex[i+1]) == '-':
            found_idx.append(i)
    return found_idx


def apply_switchbacks(rex, n_val) -> list:
    indices = find_switchback(rex)
    applied_switchbacks = set()
    for idx in indices:
        s = simple_reflection(int(rex[idx][2:]), n_val)
        t = simple_reflection(int(rex[idx+1][2:]), n_val)
        cut_rex = rex[1 : idx]     #Remove '0' at the beginning of rex, and remove
                                       #anything including or after the possible switchback
        parab_gens = set()             #Find path UP TO switchback, then find subgroup generated
        for refl in cut_rex:
            if elt_sign(refl) == '+':
                parab_gens.add(simple_reflection(int(refl[2:]), n_val))
            else:
                parab_gens.remove(simple_reflection(int(refl[2:]), n_val))
        J = PermutationGroup(tuple(parab_gens))
        switchbacked = switchback(J, s, t, n_val)
        if switchbacked == None:
            pass
        else:
            new_rex = tuple('0') + cut_rex + switchbacked + rex[idx+2:]
            applied_switchbacks.add(new_rex)
    return list(applied_switchbacks)


def identify_consec(rex, sign):
    """given a rex, returns a list of indices of consecutive additions
    or removals of simple reflections, depending on whether sign is 
    '+' or '-' (Candidates for UU or DD) Index is location of FIRST consecutive.
    """
    found_idx = []
    for i in range (1, len(rex) - 1):     
        # Starting at index 1 to omit '0' at beginning of rex
        if elt_sign(rex[i]) == sign and elt_sign(rex[i+1]) == sign:
            found_idx.append(i)
    return found_idx

def swap(tup: tuple, idx: int):
    """swaps items of tup in indices idx, idx+1"""
    new_tup = tup[:idx] + (tup[idx+1], tup[idx]) + tup[idx+2:]
    return new_tup

def apply_UU_DD(rex: tuple) -> list:
    consec_plus = identify_consec(rex, '+')
    consec_minus = identify_consec(rex, '-')
    consec = consec_plus + consec_minus
    swapped = []
    for idx in consec:
        swapped.append(swap(rex, idx))
    return swapped

def apply_relations(rex: tuple, n_val) -> list:
    """ Returns a list of rexes which are one relation 
    away from the given rex. 
    
    If the rex is a vertex in our graph, the list we
    get tells us which other rexes it shares an edge with
    """
    return apply_UU_DD(rex) + apply_switchbacks(rex, n_val)


def rex_graph_main(N):
    # Find rex graph for reduced expressions in S_N
    S_N = SymmetricGroup(N)
    REXES = []

    # Initializing dictionary containing all simple reflections in S_N;
    # key -> value mapping is '(i, i+1)' -> s_i (string to group element)"""
    for i in range(1, N):
        REFL_DICT[S_N(f'({i}, {i+1})')] = f's{i}'

    # Connect to databases
    MONGO_URI = os.environ.get('MONGO_URI')
    client = MongoClient(MONGO_URI) 
    rex_db = client.reduced_expressions
    rex_graph_db = client.reduced_expression_graphs
    
    parent_group = f'S_{N}'                                 
    rex_collection = rex_db[parent_group]

    # Make sure we have rexes in database
    if rex_collection.find_one() is None:
        print(f"ERROR: couldn't find any stored rexes for {parent_group}")
        raise Exception(f'Could not create rex graph, no stored rexes for {parent_group}')
        # return f'Could not create rex graph, no stored rexes for {parent_group}'
        
    stored_rexes = rex_collection.find()

    for rex in stored_rexes:
        coset_path = (rex['coset_path']).replace(' s ', 's')
        parts = coset_path.split()
        REXES.append(tuple(parts))
    graph_dict = dict()
    for rex in REXES:
        # Convert everything to strings so JS doesn't get mad
        links = [str(path) for path in apply_relations(rex, N)]
        graph_dict[str(rex)] = links
    rex_graph = Graph(graph_dict)

    nx_rex_graph = rex_graph.networkx_graph()
    print('networkx graph obtained')
    # Convert to D3-readable dictionary
    # 'name' maps the node label to a key called 'id' (standard for D3 v4+)
    d3_data = json_graph.node_link_data(nx_rex_graph, name='id')
    print('d3 data formatted: pushing to database:')
    # Insert to collection 'full'. We will later 
    # have a collection for condensed graphs,
    # under an equivalence relation
    rex_graph_db.full.insert_one({
        "group": f'{parent_group}_graph',
        "data": d3_data  # Store the whole object here
        })
    response = f'Graph generated for {parent_group}'
    print(response)
    return response





        

