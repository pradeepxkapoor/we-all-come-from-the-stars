"""Common score time for the recorded heart and the motion of the vessel.

Times measured to the nearest 25 ms in HROgg.ogg. Internal shots use a
slight propagation delay. The timing is expressive, not a diagnosis.
"""
import numpy as np
INPOINT=.31
INSERT=60.85
S1=np.array([.50,1.30,2.15,3.05,3.95,4.85,5.78,6.65,7.55,8.40,9.22,10.05,10.88,11.73,12.58,13.45,14.35,15.23,16.10])
S2=np.array([.75,1.62,2.48,3.35,4.20,5.12,6.08,6.85,7.85,8.70,9.47,10.35,11.18,11.98,12.83,13.73,14.62,15.51,16.37])
TIMES=S1-INPOINT+INSERT
def phase(t):
    return float(2.*np.pi*np.interp(t-.04,TIMES,np.arange(len(TIMES))))
