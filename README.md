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

---

## Submission for CS322
A video demo of the app can be accessed here: 
- Canvas: https://canvas.uoregon.edu/files/folder/users_140482?preview=23122540
- Drive (in case the Canvas upload doesn't work): https://drive.google.com/file/d/14rDLCQzLNqDRpdLyRYtyIxtHyVpsy7-T/view?usp=share_link


- **What is cool about your project?** Making this project allowed me to dive back into an undergrad research project I did a couple summers ago. Me and the other student I was working with had very limited programming knowledge at the time, so it was extremely rewarding to design a much more user friendly way to display the results from our research (that being the outputs of the SageMath scripts). Additionally, this project used ideas developed in part by a UO math professor (Ben Elias), so it's also extremely unique. And even without considering the math, I love watching the simulation of the rex graph for S_4 (I had only been able to get good renders of it as a static image before now).
  
- **What AI tool(s) did you use, and for what specific tasks?** I used Gemini 3, primarily for generating chunks of HTML and JavaScript code. I had never worked with D3js before, and I was able to have Gemini write the framework for the D3 simulation, which I was then able to modify to work in my template. Gemini was also helpful for CSS formatting, and I had it generate skeletons for most of the CSS I included. I found Gemini to be much less useful at generating Python, and tended to over-complicate things. Though, in terms of Python, it was helpful for generating very short string parsing scripts: this was useful, given that the SageMath code works with tuples of strings, which seemed to cause issues when trying to convert to JSON the naive way.

- **What did you learn by applying the code / building the project?** Learning the Javascript library D3js was much easier than I thought, and I think it'll be super fun to apply that experience in future projects requiring any sort of data visualization. I also think I signifigantly improved my understanding of JQuery/AJAX, which was a bit of a weak point for me going in. Likewise, I spent a lot more time on this project experimenting with formatting and colors (CSS, etc), and I feel I've learned a great deal in that regard as well.
  
- **What were the main technical challenges? How did you solve them?** 
Adapting the SageMath code to work in the containerized setup was a massive pain, given that it previously worked on pickling data and file read/writes. I was initially hoping to have data be sent piece by piece as it's generated, as opposed to all at once when SageMath is done running it's script, but sending all of the data to the database after and accessing it via the database API proved to be a significantly easier and cleaner to implement. Another particularly thorny spot was getting the graph simulation to settle nicely for n=4. It kept begin jagged, or jittery, or knotted. Using Canvas instead of svg for the D3js graph turned out to be the solution! The way it calculated link strength turned out to work much better, and it happened to be accompanied by immense performance increases in the simulation!

