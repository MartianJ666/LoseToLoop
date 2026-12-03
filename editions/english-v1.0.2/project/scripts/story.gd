extends RefCounted
# Objects describe what can be observed. Interpretations belong to the shopkeeper.
const EVIDENCE={
	"pause":["空下来的两拍","唱片 01 / 33 转 / 细针","第四拍后空了两拍，最后两个音仍然清楚\n先保留这段空白，不把它当成损坏"],
	"musicbox":["旧音乐盒","档案角 / 留存的试听","盒底刻着 M，J，机芯已经取走\n送修前的试听，也在同一个地方停了两拍"],
	"knock":["雨里的三下敲击","唱片 02 / 环境声","两短一长，声音很近\n雨在远处，敲击像是来自桌沿"],
	"response":["落在空拍里的声音","两张唱片 / 第二张后移一拍","敲击落进了旋律的停顿，最后两个音才接着响起\n它们可能是同一个房间里的两份录音"],
	"photo":["照片里的空位","旧抽屉 / 背面有字","琴边站着一个人，凳子上没有人\n桌边露出刻着 M，J 的音乐盒，背面写着「给小满，别急，我等你」"],
	"memory":["同一个音乐盒","照片与实物 / 刻痕吻合","照片里的盒子有机芯，现在却缺了一枚\n右边那扇门，也和店里的后室很像"]
}
const MEMORY={
	"keys":["停在第四拍","手指还压着那个键\n下一拍接不上\n\n那只手没有替我弹"],
	"stool":["脚还够不到地","琴凳很高\n鞋尖晃来晃去\n\n相片没有拍到这里\n可这个高度，我记得"],
	"hand":["三下，很轻","两短，一长\n跟雨里的声音一样\n\n敲完，手就放回桌边\n下一拍的位置还空着"]
}
const REWARD_NOTES=["旧留样还在，第一段录着脚步","圆片袋上写着：封套锁扣备用","读法写在内页，没有人删掉空拍","照片下面还压着一张机芯架签","旧门的留言：让铃声替你等着","架签上的 M，J，和盒底一样"]

static func room_line(s: RefCounted, room: String) -> String:
	if s.finished:
		return {"counter":"空纸箱还在，第三张的封套露出了一角","workbench":"原始录音还留着，刚才那两拍没有改","archive":"音乐盒装好了，取件栏还是空着"}[room]
	if s.has("memory_returned"): return "这次先记下这么多，把第一张唱片收好吧"
	if s.has("core_installed"): return "盒里的齿轮又咬在一起，手指还记得发条往哪边转"
	if s.has("memory_unlocked"):
		return {"counter":"纸条上的名字看不清，压下的笔痕却还在","workbench":"两份录音已经对上，照片里的脸却没有变清楚","archive":"架签写着后室上层，那个空位应该还能补上"}[room]
	if s.day==2:
		return {"counter":"昨天的委托已经取走，顾客在纸条背面留了几句话","workbench":"雨声也是原来的录音，先别急着擦掉","archive":"敲击离录音机很近，杯子和抽屉还在原处"}[room]
	if s.has("a_repaired"): return "那两个收尾的音，比前面的旋律更熟悉"
	return {"counter":"本来准备收店，柜台上却多了一个湿纸箱","workbench":"先找读法，原来的声音留一份","archive":"这里的旧东西都有位置，只有取件人的名字常常空着"}[room]

static func evidence_body(s: RefCounted, key: String) -> String:
	if key=="memory" and s.memory_complete():
		return "我记得高高的琴凳，还有停在键上的手\n敲击之后，旋律仍然等了两拍"
	return EVIDENCE.get(key,["旧线索","","这页暂时没有更多内容"])[2]
