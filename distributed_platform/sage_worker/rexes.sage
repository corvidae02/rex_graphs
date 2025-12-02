"""
Raven Biskup, William Doerr
University of Oregon
Undergraduate Summer Research, 2024


This script counts the number of coset reduced expressions for the 
longest element of S_N, where the integer N is defined as a global variable.
"""

# We'll need to connect to pymongo to store our reduced expressions
import os
from pymongo import MongoClient

#Global variable definitions:
TALLY = 0                #DO NOT CHANGE
REXES = set()            #DO NOT CHANGE, will become list of all rexes found for w_0 in S_N
# N = 3                    #Run the script on the symmetric group S_N
SHOW_WORK = False        #ONLY USE FOR SMALL VALUES OF N! Prints steps to terminal
# if SHOW_WORK:
#    assert (N <= 3)
SHOW_TALLY = True        #Current value of TALLY to terminal when it is 0 modulo TALLY_SPACING
TALLY_SPACING = 250
SHOW_PATHS = False       #Prints a list of all rexes founds
PATH_FILE =  False       #Creates a file containing REXES after program has been run





def my_print(li):
    for elt in li:
        print(elt, end = " ")

def my_length(elt, ref):
    """ From a reference dictionary "ref", find the length of elt.

        We'll frequently be computing the lengths of various elements
        of S_N --- it will provide a significant performance boost to 
        calculate the length of every element we'll need beforehand
        """
    return ref[elt]

def longest_coset_elt(G, li, ref):
        """In a list of elements of G, return the longest"""
        longest = G(li[0])
        length = my_length(G(li[0]), ref)
        for elt in li:
                if my_length(G(elt), ref) > length:
                        longest = G(elt)
                        length = my_length(G(elt), ref)
        return longest 


def check_reduced(length, elt, ref):
    if my_length(elt, ref) == length:
        return True
    return False

def get_simple_reflection(reflection):
    num = str(reflection)[1]
    return f's{num}'

def find_elt_lengths(G):
    """Initializes a dictionary from a permutation group G, with 
    elements as keys and their lengths as values"""
    my_dict = {}
    for elt in G:
        my_dict[elt] = elt.length()
    return my_dict

def num_rexes(n):
    """ Computes the number of coset reduced expressions for the longest element of S_n """
    S_n = SymmetricGroup(n)
    elt_lengths = find_elt_lengths(S_n)

    # Defining recursive function to run inside num_rexes
    def find_rexes(available, cur_word, cur_len, parab_gens, coset_path = ('0')):
        """
        Recursively searches for rexes in S_n, increments global variable TALLY when one is found.
        ------------------------------------------------------------------------------------------------
        available: List of simple reflections that may be added to a path.
        cur_word: Current word in S_n represented.
        cur_len: Amount of simple reflections in cur_word, unreduced.
        parab_gens: List of generators of the current parabolic subgroup.
        coset_path: Path of current expression
        """
        dest_subgp = PermutationGroup(tuple(parab_gens))
        if check_reduced(cur_len, cur_word, elt_lengths) == False:
            # Word no longer reduced, return without incrementing TALLY
            if SHOW_WORK:     #DEBUG
                print(f'{cur_word} is not reduced, restarting')     
            return 
        if len(parab_gens) == 1 and binomial(n, 2) == cur_len: 
            # Only generator is identity, and maximum length acheived.
            # Thus, we have identified a reduced expression for the
            # longest element.

            # Search for variables TALLY and REXES in global scope
            global TALLY   
            global REXES

            # Add the longest element to our list
            REXES.add(coset_path)
            TALLY += 1
            if SHOW_TALLY == True and TALLY % TALLY_SPACING == 0:     #DEBUG
                print(f'Incrimenting tally to {TALLY}')
            return
        for elt in available:     # Search by adding elements to parabolic subgroup
            # if elt in parab_gens:
            #    raise Exception("Duplicate items in parab_gens, terminating")
            #DEBUG ^

            if SHOW_WORK:     #DEBUG
                print(f'Adding {elt} to subgroup')

            # Copying sets to avoid aliasing issues
            cpy_avail = available.copy()     
            cpy_gens = parab_gens.copy()

            # 
            new_path = coset_path + ('+' + get_simple_reflection(elt))
            cpy_avail.remove(elt)
            cpy_gens.add(elt)
            rel_longest_cur = longest_coset_elt(S_n, PermutationGroup(tuple(parab_gens)), elt_lengths)     #relative longest elt of current parab. subgp
            rel_longest_dest = longest_coset_elt(S_n, PermutationGroup(tuple(cpy_gens)), elt_lengths)      #rel longest after adding generator "elt"
            left_mult = rel_longest_dest * rel_longest_cur
            new_word = left_mult * cur_word     
            new_len = cur_len + my_length(left_mult, elt_lengths)
            find_rexes(cpy_avail, new_word, new_len, cpy_gens, new_path)
        for elt in parab_gens:      #Search by removing generators from parabolic subgroup
            if elt == S_n('()'):
                pass
            else:
                if SHOW_WORK: 
                    print(f'Removing {elt} from subgroup') 
                cpy_gens = parab_gens.copy()     #Copying sets to avoid aliasing issues
                new_path = coset_path + ('-' + get_simple_reflection(elt))
                cpy_gens.remove(elt)
                cpy_avail = available.copy()
                cpy_avail.add(elt)
                find_rexes(cpy_avail, cur_word, cur_len, cpy_gens, new_path)
                # End of function find_rexes
 
    # ---------------------------------------------------------
    # Initializing avail to contain all simple reflections in S_n
    avail = set()
    for i in range(1, n):
        # interating with range(1, n) gives us simple reflections
        # from 1 to n-1
        avail.add(S_n(f'({i}, {i+1})'))     
    
    # Find all rexes that can be built starting from the trivial subgroup
    # and the identity word 
    find_rexes(avail, S_n('()'), 0, set([S_n('()')]))  


def rex_list_main(N):
    ####################################################
    # Connect to the Mongo client and initialize a 
    # database called 'reduced_expressions'
    MONGO_URI = os.environ.get('MONGO_URI')
    client = MongoClient(MONGO_URI) 
    rex_db = client.reduced_expressions

    # Now we can connect to the collection within this      
    # database corresponding the relevent symmetric group.  
    parent_group = f'S_{N}'                                 
    rex_collection = rex_db[parent_group]                      
    #########################################################
    num_rexes(N)
    print(f'Found {TALLY} rexes for the longest element of S_{N}!')
    if SHOW_PATHS:
        for item in REXES:
            my_print(item)
            print("\n")
        #print(REXES)
    if PATH_FILE:
        f = open(f"rexes_S{N}", "x")
        f.write(str(REXES))
    print('adding reduced expressions to database')
    for rex in REXES:
        rex_string = ""
        # we first get a nice string representation of
        # the reduced expression
        for simple_reflection in rex:
            rex_string += f'{simple_reflection} '
        # Now we can add a document with this info
        # to our collection of rexes in S_N
        document = { 'coset_path': rex_string }

        # If this rex is not already recorded, create a document for it
        if rex_collection.find_one(document) is None:
            rex_collection.insert_one(document)
        else: print(f"Rex already in database: {rex_string}")
    print('database push complete')
    # Function exited correctly
    return f'Found {TALLY} rexes for the longest element of S_{N}!'
  







