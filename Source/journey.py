"""Continuous master camera clock. Film seconds -> coordinates in the studies.
The local clocks do not accelerate abruptly at an edit. Sound has the inverse
map as well, so the actions and their acoustic transients can be moved together.
"""
import math, bisect
from scipy.interpolate import PchipInterpolator
from scipy.optimize import brentq
LENGTH=90
# Lock the first and last frames of the terrestrial time compression.
# Set the body segment to exact seconds through the heartbeat.
POINTS=[
 (4.98,.0),(5.41,.091),(5.85,.517),(6.65,1.53),(8.01,3.72),(10.97,7.75),(11.23,8.15),
 (13.49,10.92),(16.09,14.15),(19.04,18.08),(20.37,19.80),(21.29,20.93),
 (22.09,21.95),(24.49,24.74),(25.02,25.363),(27.62,28.55),
 (30.44,32.1),(31.75,32.8),(33.12,33.72),(35.84,37.55),
 (38.08,40.41),(40.23,43.12),(41.12,44.149),(42.47,45.64),
 (44.73,48.33),(45.83,49.58),(47.32,51.14),(48.27,52.08),
 # The ocean contains a second clock. The sunlit surface slows overhead.
 (49.59,52.49),(53.61,52.99),(55.12,53.4),
 (56.42,54.87),(58.68,57.41),(60.03,58.85),(61.52,60.5),
 (63.17,62.15),(67.62,66.6),(69.87,68.85),(71.3,69.99),
 (73.87,71.64),(75.89,73.2),(79.47,76.268),(84.77,80.91),
 (86.41,82.41),(90.,86.)]
X,Y=zip(*POINTS)
curve=PchipInterpolator(X,Y)
def local(f):
    if f<=4.98:return 0.
    return float(curve(f))
def actual(t):
    if t<=0:return 4.98+t*.71
    if t>=86:return 90.+(t-86)
    return brentq(lambda f:float(curve(f))-t,4.98,90.)
def transitions(cuts):
    return [(name,actual(t) if t>0 else 0.,width,assets) for name,t,width,assets in cuts]
# The sign identifies the foreground/background pass of a shared occlusion.
def crossing(cuts,film):
    for j,(_,c,w,_) in enumerate(cuts):
        if j and abs(film-c)<w*.5:
            return j, (.5+(film-c)/w)
    return 0,0.
