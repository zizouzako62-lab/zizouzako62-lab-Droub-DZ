extends RefCounted

# Authored route studies. Each index is one two-digit administrative code.
const corridors=[
[31,27,2,44,42,9,16,35,15,6,18,21,23,36],
[31,46,13,22,31],[22,29,48,2],[29,20,22],[20,45,63,13],[45,8,52,37],
[48,14,38,44],[14,64,65,67,26,9],[26,10,34,19,43,25,24,41,36],
[10,35],[10,28,68,17,3,47,58,53,11,54],[6,19,5,61,7,57,55,30,33,56,11],
[34,28,60,61],[25,5],[25,4,40,12,41],[12,62,39,55],[39,57],[7,51,66,17,65],
[3,59,32,69,49,1,50],[20,32],[52,1,53],[49,58],[30,47],[59,14],[68,51],[15,6]]
var ids={10:3}
var locations={}
var service={}
var first=0

func point(row):
	return Vector2((row.approx_lon-3.90)*111320*cos(deg_to_rad(36.375)),(36.375-row.approx_lat)*111320)/27.0

func build(d,cat):
	for row in cat.wilayas:
		locations[int(row.code)]=point(row)
	if not cat.owned.has("DZ_MAP_FULL"): return
	first=d.nodes.size()
	for row in cat.wilayas:
		var code=int(row.code)
		if code==10: continue
		ids[code]=d.nodes.size()
		service[d.nodes.size()]=row
		d.nodes.append(locations[code])
	var links=[]
	for line in corridors:
		for i in range(1,line.size()):
			var a=line[i-1]
			var b=line[i]
			var from=ids[a] if a!=10 else exit_for(b)
			var to=ids[b] if b!=10 else exit_for(a)
			var link=[mini(from,to),maxi(from,to)]
			if link not in links:
				links.append(link)
				d.paths.append(link)
	d.build_graph()
	for code in ids:
		if code==10: continue
		var start=ids[code]
		var next=d.graph.get_point_connections(start)[0]
		var name2=service[start].town
		var career=d.events.size()<d.LOCAL_EVENTS+28
		d.events.append({"title":name2+(" GP" if career else " TT"),"route":[start,next],"cash":2600 if career else 750,"ar":service[start].ar,"ai":2 if career else 0})

func exit_for(code):
	return {26:27,34:10,35:29,28:33}[code]

func nearest_service(d):
	for i in service:
		if d.p.distance_to(d.nodes[i])<18: return i
	return -1
