"""
Raven Biskup, William Doerr
University of Oregon
Undergraduate Summer Research, 2024

This script generates the coset rex graph for w_0 in S_N
"""

import pickle     #For saving and loading large objects


N = 5     #Change to set S_n
S_N = SymmetricGroup(N)


"""Initializing dictionary containing all simple reflections in S_N;
    key -> value mapping is '(i, i+1)' -> s_i (string to group element)"""
REFL_DICT = {}
for i in range(1, N):
    REFL_DICT[S_N(f'({i}, {i+1})')] = f's{i}'


"""Create the list of rexes 'REXES' from a file"""
with open(f'rexes_S{N}') as f:            
    REXES = ast.literal_eval(f.read())     #Create the list of rexes REXES from a file


"""
----------------------------------------------------------------------------------
Function definitions:
"""


def elt_sign(elt):
    """Returns the '+' for an expression like '+s3',
    or the same with '-'
    """
    return elt[0]

def simple_reflection(i):
    return SymmetricGroup(N)(f'({i}, {i+1})')
    
def get_refl_symbol(refl):
    """Returns symbols as a string for a simple reflection.
    ie, (1, 2) ---> 's1'
    """
    return REFL_DICT[refl]

def rel_longest(H):
        """Returns the longest element from a subgroup H"""
        G = SymmetricGroup(N)
        li = H.list()
        longest = H(li[0])
        length = G(longest).length()
        for elt in li:
                if G(elt).length() > length:
                        longest = G(elt)
                        length = G(elt).length()
        return longest 


def switchback(J, s, t):
    """Applies switchback relation on
        [J +s -t]"""
    #print('Starting switchback function')
    w_J = rel_longest(J)     
    Js_gens = list(J.gens())
    Js_gens.append(s)
    Js = PermutationGroup(Js_gens)
    w_Js = rel_longest(Js)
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


def apply_switchbacks(rex) -> list:
    indices = find_switchback(rex)
    applied_switchbacks = set()
    for idx in indices:
        s = simple_reflection(int(rex[idx][2:]))
        t = simple_reflection(int(rex[idx+1][2:]))
        cut_rex = rex[1 : idx]     #Remove '0' at the beginning of rex, and remove
                                       #anything including or after the possible switchback
        parab_gens = set()             #Find path UP TO switchback, then find subgroup generated
        for refl in cut_rex:
            if elt_sign(refl) == '+':
                parab_gens.add(simple_reflection(int(refl[2:])))
            else:
                parab_gens.remove(simple_reflection(int(refl[2:])))
        J = PermutationGroup(tuple(parab_gens))
        switchbacked = switchback(J, s, t)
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
    for i in range (1, len(rex) - 1):     #Starting at 1 to omit '0' at beginning of rex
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

def apply_relations(rex: tuple) -> list:
    return apply_UU_DD(rex) + apply_switchbacks(rex)


def main():
    graph_dict = {}
    for rex in REXES:
        graph_dict[rex] = apply_relations(rex)
    rex_graph = DiGraph(graph_dict).reverse()
    if True:
        f = open(f"rex_graph_S{N}", "xb")
        pickle.dump((rex_graph.to_dictionary()), f)
    print('Graph generated')
    """
    rex_graph.show(vertex_labels = False, vertex_size=.0001, edge_thickness=.1, iterations = 100000, dpi = 2000)
    rex_graph.show(method = 'js', vertex_labels=False, edge_labels=False, edge_partition=[], force_spring_layout=True,
                    charge=-10000, link_distance=50, link_strength=10, gravity=0.04, vertex_size=5, 
                    edge_thickness=1)
    #print(len(rex_graph.sources()))
    """
    
    
    



main()




        

