# Distributed SageMath Computation Platform

*Repo URL:* https://bitbucket.org/ravenb_proj/rex_graphs/src/main/

This application is an extension of an University of Oregon undergraduate mathematics research project conducted by Raven Biskup and William Doerr in the Summer of 2024, under guidance of Professor Ben Elias. It works to visualize "reduced coset expressions" (abbreviated as "rexes") for Coxeter Groups, currently only in the special case of the longest element of the Symmetric Group $S_n$ (this is the permutation that reverses the order of the set $\{1, 2, \cdots, n\}$).

The particular theory of Coxeter presentations used in this project was developed in "a Singular Coxeter Presentation" by Elias and Ko: https://arxiv.org/abs/2105.08563

## Author
Raven Biskup
ravenb@uoregon.edu

## Architecture
**Flask version 3.1.2** and **MongoDB version 4.4**
 - **```flask_app```**: Entry point for users, rendering an HTML page using AJAX. It allows users compute and view reduced expressions and reduced expression graphs, as well as clear the database if desired.
   - Reduced expression graphs are rendered and simulated with D3js.
   - JQuery used for AJAX functionality
 - **```sage_worker```**: SageMath logic from original research project, adapted to function within the distributed platform
 - **```db_service```**: Flask-RESTful API interacting with the database. SageMath can generate large amounts of data, so this helps the web app recover the results from SageMath's computations.
 - **```mongo_db```**: Premade database image, which will store the data produced by SageMath

## Usage
To run locally, clone the repo onto your device. There is a provided ```credentials_skel.ini``` file in the directory ```flask_app```. The file should be copied to ```credentials.ini``` and filled in with an approprioate secret key (a long random string).

From the directory ```distributed platform```, run the command ```docker compose up```. This will start all containers in the application. The web interface will be served to ```http://localhost:5000```, and the database REST api on ```http://localhost:5001```

---

One must first choose the Symmetric Group to run the program on by specifying $n$. Currently, the maximum allowed value is 4, as computation times can be upwards of two hours for $n > 4$.

Lists of rexes and rex graphs cannot be displayed before SageMath has computed them, so 'compute rexes' should be selected first. After the first computation, the list will remain stored in the database unless deleted.

The reduced expression graphs &Gamma; that SageMath generates have the reduced expressions as vertices. Two vertices are connected by an edge if we can get from one to the other by applying a single relation. These relations may be of type UU (up-up), DD (down-down), or Switchback, and are defined in the Elias-Ko paper.

**Note**: The reduced expression graphs in the case of $S_1$ and $S_2$ are both trivial, having a single vertex and zero edges. 


