import ast
import time
import pickle
EQ_CLASS_TALLY = 0    #DO NOT CHANGE
COMM_CLASSES = []     #DO NOT CHANGE, will become list of all commutation classes
N = 5
start = time.time()
with open(f'rexes_S{N}') as f:            
    REXES = ast.literal_eval(f.read())     #Create the list of rexes REXES from a file
print("File read complete")

S_N = SymmetricGroup(N)
REFL_DICT = {}
for i in range(1, N):
    REFL_DICT[S_N(f'({i}, {i+1})')] = f's{i}'


def elt_sign(elt):
    """Returns the '+' for an expression like '+s3',
    or the same with '-'
    """
    return elt[0]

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
    comm_idxs = []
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
            if len(new_rex) == len(rex):
                comm_idxs.append(idx)
    return comm_idxs


def swap(tup: tuple, idx: int):
    """swaps items of tup in indices idx, idx+1"""
    new_tup = tup[:idx] + (tup[idx+1], tup[idx]) + tup[idx+2:]
    return new_tup

def add_if_new(elt, li):
    if elt in li:
        pass
    else:
        li.append(elt)


def find_comm_switchback(rex):
    """Given a rex, identifies the location of CANDIDATES for commuting switchback relations:
        +s +t -s -t ~ +s -s +t -t, if s and t are distant
        Does NOT check if 'in-between' simple reflections absent in prior path"""
    idxs = []
    for i in range(1, len(rex) -1):
        if (abs(int(rex[i][2]) - int(rex[i+1][2])) > 1 and 
            rex[i][0] == '+' and
            rex[i][0] == '-'):     #checking for +s -t
            idxs.append(i+1)
        if (abs(int(rex[i][2]) - int(rex[i+1][2])) > 1 and 
            rex[i][0] == '-' and
            rex[i+1][0] == '+'):     #checking for -t +s
            idxs.append(i)  
    return(idxs)

def check_comm_switchback(rex, idx):
    """Given the index 'idx' of a candidate for a commutative switchback on a reduced
    exp 'rex', check the validity of said switchback (no in-between simple refl on
    prior path)
    """
    cut_rex = rex[1 : idx]     #Remove '0' at the beginning of rex, and remove
                                   #anything including or after the possible switchback
    parab_gens = set()             #Find path UP TO switchback, then find subgroup generated
    for refl in cut_rex:
        if elt_sign(refl) == '+':
            parab_gens.add(refl[1:])
        else:
            parab_gens.remove(refl[1:])
    refl_1 = int(rex[idx+1][2])    #Converts simple refl to int ('s3' -> 3)
    refl_2 = int(rex[idx+2][2])
    top = max(refl_1, refl_2)
    bottom = min(refl_1, refl_2)
    in_between_gens = set(f's{i}' for i in range(bottom+1, top))    #Find all simple refl between 
                                                                    #ones to be swapped
    if in_between_gens.issubset(parab_gens):
        return False     #All in-between simple refl present in path, cannot apply comm switchback
    return True          #At least one missing, can apply comm switchback


def find_commutation_classes(rexes):
    def expand_eq_classes(eq_class: set, prev_len: int):
        new_len = len(eq_class)
        if prev_len == new_len:
            global EQ_CLASS_TALLY
            EQ_CLASS_TALLY += 1
            print(f'Eq. class fully expanded. Tally = {EQ_CLASS_TALLY}')
            return
        for i in range(prev_len, new_len):
            rex = eq_class[i]
            consec_plus = identify_consec(rex, '+')
            consec_minus = identify_consec(rex, '-')
            comm_switchback = apply_switchbacks(rex)
            to_remove = []
            consec = consec_plus + consec_minus + comm_switchback
            for idx in consec:
                swapped = swap(rex, idx)
                add_if_new(swapped, eq_class)
                rexes.discard(swapped)
        expand_eq_classes(eq_class, new_len)
    eq_class = [rexes.pop()]
    expand_eq_classes(eq_class, 0)
    global COMM_CLASSES
    COMM_CLASSES.append(set(eq_class))
    while len(rexes) > 0:
        #print(f'Length of list is {len(li)}')   DEBUG
        new_eq_class = [rexes.pop()]
        expand_eq_classes(new_eq_class, 0)
        COMM_CLASSES.append(set(new_eq_class))

def merge(sup_li: list[set]) -> list[set]:
    new_li = []
    new_li.append(sup_li[0])
    for elt_1 in sup_li[1:]:
        no_overlap = True
        for elt_2 in new_li:
            if len(elt_1.intersection(elt_2)) != 0:
                no_overlap = False
                for rex in elt_1:
                    elt_2.add(rex)
                break
        if no_overlap == True:
            new_li.append(elt_1)
    if len(new_li) == len(sup_li):
        return new_li
    return merge(new_li)
        



def main():
    find_commutation_classes(REXES)
    global COMM_CLASSES
    merged_comm_classes = merge(COMM_CLASSES)
    sizes = []
    comm_dict = {}
    for comm_class in merged_comm_classes:
        comm_dict[len(comm_dict)] = comm_class 
        sizes.append(len(comm_class))  
    print(f'There are {len(sizes)} commutation classes, of the following sizes:')
    print(sizes)
    sum = 0
    for size in sizes:
        sum += size
    print(sum)
    if True:
        f = open(f"comm_classes_S{N}", "xb")
        pickle.dump(comm_dict, f)


main()
end = time.time()
#print(f'Runtime is {end - start}')




