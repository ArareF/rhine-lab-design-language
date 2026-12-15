from enh import *
from tile import *
med=cv2.imread(SP+'/out/rect_base35.png')
e=clahe(med,clip=4.0,grid=14)
cv2.imwrite(SP+'/out/rect_b35_clahe.png',e)
tile(e,-30,-30,1030,620,width=1500,out=SP+'/out/b_tl.jpg')
tile(e,1970,1370,3030,2030,width=1500,out=SP+'/out/b_br.jpg')
