extends RefCounted
var sheets={}
var cells={}
const SIZE={"Kitsune":1.28,"Bloom":1.34,"Gilded":1.73}
func _init():
	var file=FileAccess.open("res://art/anchors.txt",FileAccess.READ)
	while file.get_position()<file.get_length():
		var a=file.get_csv_line()
		if a.size()<9: continue
		var name=a[0]
		if !sheets.has(name):
			sheets[name]=load("res://art/"+name+".png")
			cells[name]=[]
		var r=Rect2(float(a[2]),sheets[name].get_height()-float(a[3])-float(a[5]),float(a[4]),float(a[5]))
		var pivot=Vector2(float(a[6]),float(a[7]))
		var size=SIZE.get(name,1.72)/float(a[8])
		cells[name].append([r,pivot,size])
