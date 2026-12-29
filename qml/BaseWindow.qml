import QtQuick.Dialogs
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: root
    visible: true
    width: 1200; height: 760
    minimumWidth: 1040; minimumHeight: 700
    color: dark?"#081527":"#eff3f9"; title: "CampusPark | Integrated University Parking Management System"
    font.pixelSize: 15

    property bool movingBike:false
    signal travel(string space,bool outbound)
    property bool wasMaximized:false
    function present(){
        if(visibility===Window.FullScreen){
            if(wasMaximized) showMaximized()
            else showNormal()
        } else {
            wasMaximized=visibility===Window.Maximized
            showFullScreen()
        }
    }
    Shortcut {sequence:"F11";autoRepeat:false;onActivated:root.present()}
    Shortcut {sequence:"Escape";enabled:root.visibility===Window.FullScreen && !popup.visible && !payment.visible && !exportDialog.visible && !backupWarning.visible && !addUser.visible;onActivated:root.present()}
    property bool motion:true
    property bool sound:true
    function cue() { if(sound && desk) desk.playCue() }
    function firstFree(zone) {
        let slot=dataSet.bays.slice(zone*8,zone*8+8).find(b=>b.free&&!b.held)
        if(!slot) return
        bay=slot.name; mode=0; quoted=false; ok=true
        notice="Selected "+bay+"  /  Confirm the plate before check-in."
    }
    property real reveal:1
    onPageChanged: if(motion) entrance.restart()
    NumberAnimation {id:entrance;target:root;property:"reveal";from:0;to:1;duration:220;easing.type:Easing.OutCubic}
    onMotionChanged:if(!motion){entrance.stop();reveal=1}
    component Glide: Behavior {
        enabled:root.motion
        NumberAnimation {duration:150;easing.type:Easing.OutCubic}
    }
    property var dataSet:emptyState
    property var emptyState:({reserved:0,records:[],drivers:[],total:0,bays:[],available:0,occupied:0,registered:0,completed:0,revenue:0})
    property string bay: "A01"
    property bool quoted: false
    property var quoteInfo: ({amount:0,base:0,message:""})
    property int nowSec: Math.floor(Date.now()/1000)
    property var holds: dataSet.bays.filter(b=>b.held).sort((a,b)=>a.expires-b.expires)
    property bool autoFilled:false
    property var currentDriver: dataSet.drivers.find(d=>d.plate===plate.text.trim().toUpperCase())
    property var currentTicket: dataSet.records.find(r=>r.id===ticket.text.trim().toUpperCase())
    function remaining(b) {
        let seconds=Math.min(1800,Math.max(0,b.expires-nowSec))
        return Math.floor(seconds/60)+"m "+String(seconds%60).padStart(2,"0")+"s"
    }
    function chooseDriver(key) {
        plate.text=key
        if(currentDriver) {autoFilled=true;owner.text=currentDriver.owner;kind.currentIndex=currentDriver.kind==="Car"?0:1}
    }
    function chooseHold(id,key) {
        page=0;mode=0;bay=id;quoted=false;chooseDriver(key)
        ok=true;notice="Reserved for "+key+" in "+id+"   /   Park or release the hold."
    }
    function openTicket(id) {
        page=0;mode=1;ticket.text=id
        if(currentTicket){bay=currentTicket.space;leave.value=Math.min(24,currentTicket.start+1)}
        perform("ticket")
    }
    Timer {
        interval:1000;running:signedIn;repeat:true
        onTriggered:{
            nowSec=Math.floor(Date.now()/1000)
            if(holds.length && holds[0].expires<=nowSec){
                dataSet=desk.snapshot()
                if(!payment.visible && !quoted){ok=true;notice="Hold expired. Availability updated."}
            }
        }
    }
    property bool ok: true
    property string notice: "Register a vehicle or look up an existing plate."
    function perform(action) {
        let r = desk.run(action,plate.text,owner.text,kind.currentIndex,bay,
                         action==="park" ? entry.value : leave.value,ticket.text)
        nowSec=Math.floor(Date.now()/1000)
        notice = r.message
        ok = r.ok
        if(ok && action==="quote")quoteInfo=r
        if(!ok && action==="park" && !currentDriver)notice="Enter a plate and owner, then click Register before parking."
        if(ok && action==="vehicle"){
            chooseDriver(plate.text.trim().toUpperCase())
            let hold=holds.find(b=>b.held===plate.text)
            let match=dataSet.records.find(r=>r.active && r.plate===plate.text.trim().toUpperCase())
            if(match){bay=match.space;notice+="   /   Parked in "+bay}
            else if(hold){bay=hold.name;notice+="   /   Held "+bay+"   /   "+remaining(hold)}
            else notice+="   /   No active ticket"
        }
        if(ok && action==="register")autoFilled=true
        if(r.issued) { cue(); ticket.text = r.issued; mode=1;leave.value=Math.min(24,entry.value+1);showCode() }

        quoted = ok && action==="quote"
        dataSet = desk.snapshot()
        if(r.issued && motion){movingBike=kind.currentIndex===1;travel(bay,false)}
    }
    component Heading: Label { font.bold: true; font.pixelSize: 20; color:root.ink }
    component Panel: Rectangle { radius: 16; color:root.surface; Layout.fillWidth: true }
    component Action: Button {
        id: btn
        scale:motion && down?0.96:1
        Glide on scale {}
        Glide on opacity {}
        property bool primary: false
        Layout.fillWidth: true
        implicitHeight: 40
        opacity: enabled ? 1 : 0.45
        background: Rectangle {
            radius: 8
            Behavior on color {enabled:motion;ColorAnimation {duration:120}}
            color: btn.primary ? (btn.hovered ? "#1642bc":"#245be5") : (btn.hovered ? "#d6e3fc":"#eef3ff")
        }
        contentItem: Text {
            text: btn.text; color: btn.primary ? "white":"#234b9c"
            font.bold: true; font.pixelSize: 14
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        }
    }
    property int page: 0
    property bool sharing:false
    onSignedInChanged:if(!signedIn)sharing=false
    function broadcast(){if(sharing && !desk.publishBoard(dataSet.bays)){sharing=false;notice="Cannot write campus-board.json";ok=false}}
    onDataSetChanged:broadcast()
    Timer {running:sharing && signedIn;interval:3000;repeat:true;onTriggered:broadcast()}
    property bool signedIn:false
    property bool administrator:false
    property bool setup:desk?desk.initial():false
    property bool dark:desk ? desk.nightMode() : false
    property string username:""
    property color surface:dark?"#172b47":"white"
    property color ink:dark?"#eef5ff":"#12294a"
    property color muted:dark?"#b4c9df":"#64748b"
    function signIn() {
        let r=desk.login(account.text,secret.text,setup)
        secret.clear()
        if(!r.ok){loginMsg.text=r.message;return}
        loginMsg.text="";account.clear();setup=false
        username=r.user;administrator=r.admin;dataSet=desk.snapshot();signedIn=true
    }
    function signOut(){
        finder.clear();desk.logout();signedIn=false;administrator=false
        dataSet=emptyState;page=0;mode=0;quoted=false;bay="A01";ok=true
        plate.clear();owner.clear();ticket.clear();search.clear();doc={}
        benefit.currentIndex=0;notice="Register a vehicle or look up an existing plate."
        username="";periodBox.currentIndex=0;statusFilter.currentIndex=0;historyDays.currentIndex=0;account.forceActiveFocus()
    }

    Rectangle {
        anchors.fill:parent;visible:!signedIn;color:"#102344";z:50
        Rectangle {
            anchors.centerIn:parent;width:420;height:452;color:surface;radius:22
            ColumnLayout {
                anchors.fill:parent;anchors.margins:34;spacing:14
                Heading {text:"Campus<font color='#179c85'>Park</font>";font.pixelSize:31}
                Note {text:"University Parking Management";font.letterSpacing:1.6}
                Heading {text:setup?"Create first administrator":"Sign in";Layout.topMargin:12}
                Field {id:account;placeholderText:"Username (3–32 characters)";maximumLength:32;onAccepted:secret.forceActiveFocus()}
                Field {id:secret;placeholderText:"Password (8+ characters)";echoMode:TextInput.Password;maximumLength:128;onAccepted:signIn()}
                Action {text:setup?"Create administrator":"Sign in";primary:true;onClicked:signIn()}
                Note {id:loginMsg;Layout.fillWidth:true;wrapMode:Text.WordWrap;color:dark?"#ffadb7":"#ae233b"}
                Item {Layout.fillHeight:true}
                Note {text:"Local accounts on this computer only."}
            }
        }
    }
    Popup {
        id:addUser;modal:true;anchors.centerIn:parent;width:400;height:330;padding:24
        background:Rectangle {radius:16;color:surface}
        onClosed:{newUser.clear();newPass.clear();addMessage.text=""}
        ColumnLayout {
            anchors.fill:parent;spacing:12
            Heading {text:"New operator"}
            Field {id:newUser;placeholderText:"Username";maximumLength:32}
            Field {id:newPass;placeholderText:"Password (8+ characters)";echoMode:TextInput.Password;maximumLength:128}
            Note {id:addMessage;Layout.fillWidth:true;wrapMode:Text.WordWrap}
            RowLayout {
                Action {text:"Close";onClicked:addUser.close()}
                Action {text:"Create";primary:true;onClicked:{
                    let r=desk.login(newUser.text,newPass.text,true)
                    newPass.clear();addMessage.text=r.ok?"Operator created.":r.message
                }}
            }
        }
    }
    property int mode: 0
    property string reader: "plate"
    function pick(kind) {reader=kind;picker.open()}
    FileDialog {
        id:picker
        title:reader==="plate"?"Choose a cropped plate photo":"Choose a ticket QR image"
        nameFilters:["Images (*.png *.jpg *.jpeg *.bmp)"]
        onAccepted:{busy.open();desk.scan(reader,selectedFile)}
    }
    Popup {
        id:busy;modal:true;anchors.centerIn:parent;closePolicy:Popup.NoAutoClose
        padding:28
        contentItem:Label {text:"Reading local image…"}
    }
    Connections {
        target:desk
        function onScanned(kind,result,error) {
            busy.close()
            ok=!error
            if(error){notice=error;return}
            if(kind==="plate"){
                owner.clear();chooseDriver(result)
                notice="Review the detected plate before registering or looking it up."
            } else {openTicket(result)}
        }
    }
    function suggest() {
        let r=desk.recommend(plate.text)
        ok=r.ok; notice=r.message
        if(ok) bay=r.bay;quoted=false
    }
    function settle(approve) {
        let r=desk.settle(ticket.text,leave.value,method.currentText,cash.value,approve)
        ok=r.ok; notice=r.message
        if(ok) {
            if(approve) cue()
            let spot=currentTicket.space
            movingBike=dataSet.bays.some(b=>b.name===spot && b.type==="Motorcycle")
            payment.close()
            quoted=false
            dataSet=desk.snapshot()
            if(motion)travel(spot,true)
            showCode()
        } else errorText.text=r.message
    }
    Popup {
        id:payment
        enter: Transition {
            NumberAnimation {property:"opacity";from:0;to:1;duration:root.motion?150:0}
            NumberAnimation {property:"scale";from:0.94;to:1;duration:root.motion?200:0;easing.type:Easing.OutCubic}
        }
        anchors.centerIn:parent
        width:460; height:510; padding:24; modal:true; focus:true
        closePolicy:Popup.NoAutoClose
        background: Rectangle {color:surface;radius:18}
        onAboutToShow:{errorText.text="";cash.value=0;method.currentIndex=0}
        ColumnLayout {
            anchors.fill:parent;spacing:12
            Note {text:"SIMULATED CHECKOUT     /     "+ticket.text.toUpperCase();font.bold:true}
            Heading {text:quoteInfo.message;font.pixelSize:26}
            Note {text:"Base RM "+quoteInfo.base.toFixed(2)+"   /   Savings RM "+(quoteInfo.base-quoteInfo.amount).toFixed(2)}
            Note {text:method.currentIndex===0?(cash.value>=quoteInfo.amount?"Change RM "+(cash.value-quoteInfo.amount).toFixed(2):"Balance RM "+(quoteInfo.amount-cash.value).toFixed(2)):"No real payment will be taken."}
            ComboBox {id:method;Layout.fillWidth:true;implicitHeight:44;model:["Cash","Card","Touch 'n Go","DuitNow"];onActivated:errorText.text=""}
            RowLayout {
                visible:method.currentIndex===0
                Note {text:"Cash received (RM)";Layout.fillWidth:true}
                SpinBox {id:cash;from:0;to:10000;editable:true;stepSize:1}
            }
            Note {
                Layout.fillWidth:true;wrapMode:Text.WordWrap
                text:method.currentIndex===0?"Enter the cash received in whole ringgit.":"Demo only. No funds will move or account details will be collected."
            }
            Note {id:errorText;Layout.fillWidth:true;wrapMode:Text.WordWrap;color:dark?"#ffabb5":"#b33344"}
            Item {Layout.fillHeight:true}
            Action {primary:true;text:method.currentIndex===0?"Accept cash":"Simulate approval";onClicked:root.settle(true)}
            RowLayout {
                Action {text:"Cancel";onClicked:{payment.close();perform("cancel")}}
                Action {visible:method.currentIndex!==0;text:"Simulate decline";onClicked:root.settle(false)}
            }
        }
    }
    property var doc: ({})
    function showCode() {
        doc=desk.document(ticket.text,"preview")
        if(!doc.ok){ok=false; notice=doc.message; return}
        result.text=""
        popup.open()
    }
    function saveDoc(format) {
        let r=desk.document(doc.id,format)
        result.color=r.ok?"#12684b":"#a32636"
        result.text=r.message
    }
    Popup {
        id:popup
        enter: Transition {
            NumberAnimation {property:"opacity";from:0;to:1;duration:root.motion?150:0}
            NumberAnimation {property:"scale";from:0.94;to:1;duration:root.motion?200:0;easing.type:Easing.OutCubic}
        }
        anchors.centerIn:parent
        width:448; height:568; padding:22; modal:true; focus:true
        background: Rectangle {color:surface;radius:18}
        ColumnLayout {
            anchors.fill:parent;spacing:8
            RowLayout {
                Rectangle {
                    visible:!!doc.ok && !doc.active
                    width:32;height:32;radius:16;color:"#007c62"
                    Label {anchors.centerIn:parent;text:"✓";color:"white";font.bold:true;font.pixelSize:22}
                    Connections {target:popup;function onOpened(){if(root.motion && !doc.active)stamp.restart()}}
                    NumberAnimation on scale {id:stamp;running:false;from:0.35;to:1;duration:370;easing.type:Easing.OutBack}
                }
                Heading {text:doc.active?"Parking ticket":"Payment receipt";Layout.fillWidth:true}
                ToolButton {text:"Close";onClicked:popup.close()}
            }
            Note {text:(doc.active?"Active":"Paid / "+doc.method+"")+"    /    "+(doc.id||"")+"    /    "+(doc.bay||"")}
            Image {
                source:doc.code||"";Layout.preferredWidth:232;Layout.preferredHeight:232
                Layout.alignment:Qt.AlignHCenter;smooth:false
            }
            Heading {text:doc.plate||"";textFormat:Text.PlainText;Layout.alignment:Qt.AlignHCenter}
            Note {text:"Scan for ticket ID";Layout.alignment:Qt.AlignHCenter}
            RowLayout {
                Action {text:"Save QR image";onClicked:saveDoc("png")}
                Action {text:doc.active?"Ticket PDF":"Receipt PDF";primary:true;onClicked:saveDoc("pdf")}
            }
            Note {id:result;Layout.fillWidth:true;wrapMode:Text.WrapAnywhere;font.pixelSize:13}
            Action {text:"Open export folder";enabled:result.text.startsWith("Saved ");onClicked:desk.openExports()}
        }
    }
    property string today:Qt.formatDate(new Date(nowSec*1000),"yyyy-MM-dd")
    function dateKey(offset) {
        let d=new Date(today+"T12:00:00")
        d.setDate(d.getDate()-offset)
        return Qt.formatDate(d,"yyyy-MM-dd")
    }
    function matchesPeriod(date,period) {
        return period===0 || (date>=dateKey(period===1?0:period===2?6:29) && date<=today)
    }
    function totalOf(items) {
        return items.reduce((sum,r)=>sum+Math.round(r.fee*100),0)/100
    }
    property var sales:dataSet.records.filter(r=>!r.active && matchesPeriod(r.paidDay,periodBox.currentIndex))
    property real takings:totalOf(sales)
    property var daily:Array.from({length:7},(_,i)=>{
        const day=dateKey(6-i)
        return {day:day,value:totalOf(dataSet.records.filter(r=>!r.active && r.paidDay===day))}
    })
    property real maximumDay:daily.reduce((high,d)=>Math.max(high,d.value),1)
    function exportRows(list) {
        exportResult.text=desk.exportSelection(list.map(r=>r.id))
        exportDialog.open()
    }
    Popup {
        id:exportDialog;modal:true;anchors.centerIn:parent; width:440;height:215;padding:22
        background:Rectangle {radius:16;color:surface}
        ColumnLayout {
            anchors.fill:parent
            Heading {text:"File export"}
            Note {id:exportResult;Layout.fillWidth:true;wrapMode:Text.WrapAnywhere}
            RowLayout {
                Action {text:"Close";onClicked:exportDialog.close()}
                Action {text:"Open folder";primary:true;enabled:exportResult.text.startsWith("Saved ");onClicked:desk.openExports()}
            }
        }
    }
    Shortcut {
        sequence:"Ctrl+K";enabled:signedIn && !payment.visible && !popup.visible && !addUser.visible && !exportDialog.visible
        onActivated:{navigate(5);finder.forceActiveFocus()}
    }
    property var receipts:dataSet.records.filter(r=>!r.active && r.paidDay===today)
    property var pending:holds.map(b=>({space:b.name,plate:b.held,id:"Hold",expires:b.expires}))
        .concat(dataSet.records.filter(r=>r.active).sort((a,b)=>Number(a.id.slice(1))-Number(b.id.slice(1))))
        .map(r=>Object.assign({},r,{owner:(dataSet.drivers.find(d=>d.plate===r.plate)||{}).owner||""}))
    property var matches:pending.filter(r=>[r.id,r.plate,r.owner,r.space].join(" ").toLowerCase().includes(finder.text.trim().toLowerCase()))
    function resumeItem(r){
        if(r.expires)chooseHold(r.space,r.plate)
        else openTicket(r.id)
    }
    function navigate(to) {
        if(!signedIn)return
        page=to;finder.clear();search.clear();statusFilter.currentIndex=0;historyDays.currentIndex=0
    }
    property var pages: ["Parking desk","Vehicles","Ticket history","Analytics","Holds ("+holds.length+")","Handover"]
    property var rows: (page===1 ? dataSet.drivers : dataSet.records.slice().sort((a,b)=>Number(b.id.slice(1))-Number(a.id.slice(1)))).filter(
        r => (page!==2 || matchesPeriod(r.day,historyDays.currentIndex)) && (page!==2 || statusFilter.currentIndex===0 || r.active===(statusFilter.currentIndex===1)) &&
             [r.plate,r.owner,r.kind,r.id,r.space,r.method].filter(Boolean).join(" ").toLowerCase().includes(search.text.trim().toLowerCase()))
    component Note: Label { color:root.muted; font.pixelSize:14; textFormat:Text.PlainText }
    component Field: TextField {
        Layout.fillWidth:true; implicitHeight:42; leftPadding:12
        background: Rectangle {radius:8; border.color:parent.activeFocus?"#235cf2":"#cfd9e7"}
    }
    Rectangle {
        id: rail;visible:signedIn
        width:184; height:parent.height; color:"#102344"
        ColumnLayout {
            anchors.fill:parent; anchors.margins:14; spacing:7
            Heading { text:"Campus<font color='#54dfc0'>Park</font>";color:"white";Layout.topMargin:14;Layout.bottomMargin:12 }
            Note { text:"OPERATIONS";color:"#9fb6da";font.pixelSize:11;font.letterSpacing:1.6 }
            Repeater {
                model:pages
                Rectangle {
                    Layout.fillWidth:true;implicitHeight:39;radius:9
                    Behavior on color {enabled:motion;ColorAnimation {duration:160}}
                    Rectangle {anchors.verticalCenter:parent.verticalCenter;width:4;radius:2;height:page===index?22:0;color:"#78ffe1";Glide on height {}}
                    color:page===index?"#285dee":nav.containsMouse?"#1e365b":"transparent"
                    Label { anchors.verticalCenter:parent.verticalCenter;x:12;text:modelData;color:page===index?"white":"#d4def1";font.bold:true }
                    MouseArea {id:nav;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                        onClicked:navigate(index) }
                }
            }
            Item {Layout.fillHeight:true}
            Note {text:username;color:"#bed5f9";Layout.fillWidth:true;elide:Text.ElideRight}
            Action {text:"Add operator";visible:administrator;onClicked:addUser.open()}
            Action {text:dark?"Light mode":"Dark mode";onClicked:{dark=!dark;desk.rememberNight(dark)}}
            Action {text:"Sign out";onClicked:signOut()}
            Note {text:"●   SQLite connected"; color:"#62ebcb"}
            Note {text:"Simulated payments";color:"#b7c8e4";font.pixelSize:13}
            Action {text:"Exit application";onClicked:root.close()}
        }
    }
    ColumnLayout {
        visible:signedIn;anchors {left:rail.right;right:parent.right;top:parent.top;bottom:parent.bottom;margins:20}
        spacing:14
        RowLayout {
            Heading {text:pages[page];font.pixelSize:26;Layout.fillWidth:true}
            Action {text:root.visibility===Window.FullScreen?"Exit full screen":"Present   F11";Layout.maximumWidth:135;implicitHeight:32;onClicked:root.present()}
            Action {text:root.sound?"Sound on":"Muted";Layout.maximumWidth:98;implicitHeight:32;onClicked:{root.sound=!root.sound;if(root.sound) root.cue()}}
            Action {text:motion?"Motion on":"Motion off";Layout.maximumWidth:110;implicitHeight:32;onClicked:motion=!motion}
            Action {text:"Bay guide";Layout.maximumWidth:108;implicitHeight:32;onClicked:guide.open()}
            Note {text:"Ctrl+K   Find    /    "+Qt.formatTime(new Date(nowSec*1000),"hh:mm:ss")}
        }
        RowLayout {
            spacing:10
            Repeater {
                model:["Available","Occupied","Vehicles","Paid this run","Session revenue"]
                Panel {
                    implicitHeight:82
                    scale:motion && jump.containsMouse?1.018:1
                    Glide on scale {}
                    Rectangle {
                        anchors.left:parent.left;anchors.leftMargin:15;anchors.bottom:parent.bottom;anchors.bottomMargin:7
                        height:3;radius:2;width:parent.width-30;color:dark?"#304563":"#e9eff7";visible:index<2
                        Rectangle {height:3;radius:2;color:index===0?"#12b895":"#ed6471"
                            width:parent.width*(index===0?dataSet.available:dataSet.occupied)/24
                            Glide on width {}
                        }
                    }
                    border.width:jump.containsMouse?1:0;border.color:"#5581fd"
                    MouseArea {
                        id:jump;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                        ToolTip.visible:containsMouse;ToolTip.delay:300
                        ToolTip.text:["Suggest a free bay","Open active tickets","Open vehicle list","View paid tickets","View analytics"][index]
                        onClicked:{
                            navigate([0,2,1,2,3][index])
                            if(index===1)statusFilter.currentIndex=1
                            if(index===3)statusFilter.currentIndex=2
                            if(index===0){mode=0;if(currentDriver)suggest();else plate.forceActiveFocus()}
                        }
                    }
                    Column {
                        anchors.verticalCenter:parent.verticalCenter;x:15;spacing:4
                        Note {text:modelData}
                        Heading {
                            color:dark?"#96d8ff":index===0?"#008265":index===4?"#245be5":"#102344"
                            font.pixelSize:23
                            text:[dataSet.available,dataSet.occupied,dataSet.registered,dataSet.completed,"RM "+dataSet.revenue.toFixed(2)][index]
                        }
                    }
                }
            }
        }
        RowLayout {
            visible:page===0;Layout.fillHeight:true;spacing:14
            opacity:0.65+0.35*root.reveal
            transform:Translate {y:9*(1-root.reveal)}
            Panel {
                Layout.fillHeight:true;Layout.preferredWidth:520
                ColumnLayout {
                    anchors.fill:parent;anchors.margins:17;spacing:9
                    RowLayout {
                        Heading {text:dataSet.available===0?"Lot full":dataSet.available<=3?"Low availability":"Live parking";Layout.fillWidth:true}
                        CapacityMeter { freeCount: dataSet.available; animate: root.motion }
                        Note {text:"● Held "+dataSet.reserved;color:dark?"#ffd284":"#935601"}
                        Note {text:"● Free";color:dark?"#57d6b1":"#087759"}
                        Note {text:"● Car";color:dark?"#86bbff":"#1452bc"}
                        Note {text:"● Bike";color:dark?"#ffb992":"#ac4100"}
                    }
                    Repeater {
                        model:3
                        ColumnLayout {
                            required property int index
                            property int zone:index
                            Layout.fillHeight:true
                            ZoneHeader {
                                zone: index
                                dark: root.dark
                                freeCount: dataSet.bays.slice(index*8,index*8+8).filter(b=>b.free&&!b.held).length
                                onPick: root.firstFree(index)
                            }
                            DriveLane { zone: index }
                            GridLayout {
                                columns:4;columnSpacing:7;rowSpacing:6;Layout.fillHeight:true
                                Repeater {
                                    model:dataSet.bays.slice(zone*8,zone*8+8)
                                    Rectangle {
                                        Layout.fillHeight:true;Layout.fillWidth:true;implicitHeight:34
                                        radius:8; color:modelData.held?"#ffe0a2":modelData.free?(dark?"#16473f":"#e1f6ee"):modelData.type==="Motorcycle"?"#ffdbc1":"#cce3ff"
                                        property bool selected:bay===modelData.name
                                        border.color:selected?"#275ff2":"#64a2ed";border.width:selected?2:tile.containsMouse?1:0
                                        scale:!motion?1:tile.pressed?0.95:tile.containsMouse?1.025:1
                                        Glide on scale {}
                                        Rectangle {visible:parent.selected;width:7;height:7;radius:4;x:6;y:6;color:"#275ff2"}
                                        Rectangle {
                                            anchors.fill:parent;radius:9;color:"transparent";border.width:2;border.color:"#448aff";opacity:0
                                            Connections {target:root;function onBayChanged(){if(root.motion && bay===modelData.name) pulse.restart()}}
                                            ParallelAnimation {
                                                id:pulse
                                                NumberAnimation {target:halo;property:"opacity";from:0.9;to:0;duration:420}
                                                NumberAnimation {target:halo;property:"scale";from:1;to:1.09;duration:420}
                                            }
                                            id:halo
                                        }
                                        Row {
                                            anchors.centerIn:parent;spacing:6
                                            VehicleIcon {
                                                id:vehicle
                                                visible:!modelData.free || drive.running
                                                property bool leaving:false
                                                bike:drive.running?root.movingBike:modelData.type==="Motorcycle"
                                                transform:Translate {id:shift}
                                                Connections {
                                                    target:root
                                                    function onTravel(space,outbound){
                                                        if(space!==modelData.name)return
                                                        vehicle.leaving=outbound
                                                        drive.restart()
                                                    }
                                                }
                                                ParallelAnimation {
                                                    id:drive
                                                    NumberAnimation {target:shift;property:"x";from:vehicle.leaving?0:-42;to:vehicle.leaving?46:0;duration:580;easing.type:Easing.InOutCubic}
                                                    NumberAnimation {target:vehicle;property:"opacity";from:vehicle.leaving?1:0;to:vehicle.leaving?0:1;duration:580}
                                                    onStopped:{shift.x=0;vehicle.opacity=1}
                                                }
                                            }
                                            Label {height:24;verticalAlignment:Text.AlignVCenter;text:modelData.name;font.bold:true;color:modelData.held?"#633c00":modelData.free?(dark?"#95f6ce":"#076b50"):modelData.type==="Motorcycle"?"#923600":"#103d87"}
                                        }
                                        MouseArea {
                                            id:tile;hoverEnabled:true
                                            ToolTip.visible:containsMouse;ToolTip.delay:450
                                            ToolTip.text:modelData.held?"Held   /   "+remaining(modelData):modelData.free?"Select "+modelData.name:modelData.type+"   /   "+modelData.ticket
                                            anchors.fill:parent;cursorShape:Qt.PointingHandCursor
                                            onClicked:{
                                                bay=modelData.name
                                                if(modelData.free) {quoted=false;mode=0;notice="Selected "+bay;ok=true;if(modelData.held){chooseHold(bay,modelData.held)}}
                                                else {openTicket(modelData.ticket)}
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Note {text:"Select any free bay or click a vehicle to check out.";font.pixelSize:13}
                }
            }
            Panel {
                Layout.preferredWidth:340;Layout.fillHeight:true
                ColumnLayout {
                    anchors.fill:parent;anchors.margins:18;spacing:10
                    RowLayout {
                        Action {text:"Check in";primary:mode===0;onClicked:mode=0}
                        Action {text:"Checkout";primary:mode===1;onClicked:mode=1}
                    }
                    ColumnLayout {
                        visible:mode===0;spacing:6
                        Action {text:"Read plate image";onClicked:pick("plate")}
                        Field {
                            id:plate;placeholderText:"Plate number";maximumLength:20
                            onTextEdited:{
                                if(currentDriver)chooseDriver(plate.text)
                                else if(autoFilled){owner.clear();autoFilled=false}
                            }
                            onAccepted:perform("vehicle")
                        }
                        Field {id:owner;readOnly:!!currentDriver;placeholderText:"Owner name";maximumLength:60}
                        ComboBox {id:kind;enabled:!currentDriver;model:["Car   /   RM3 per hour","Motorcycle   /   RM1 per hour"];Layout.fillWidth:true}
                        RowLayout {
                            Action {text:currentDriver?"Clear form":"Register";onClicked:{
                                if(currentDriver){autoFilled=false;plate.clear();owner.clear();kind.currentIndex=0;plate.forceActiveFocus();notice="Ready for a new vehicle.";ok=true}
                                else perform("register")
                            }}
                            Action {text:"Look up / Locate";onClicked:perform("vehicle")}
                        }
                        Item {Layout.fillHeight:true}
                        RowLayout {
                            Action {text:"Hold 30 min";onClicked:perform("reserve")}
                            Action {text:"Release hold";onClicked:perform("release")}
                        }
                        RowLayout {
                            Note {text:"Entry hour";Layout.fillWidth:true}
                            SpinBox {id:entry;from:0;to:23;value:9}
                        }
                        RowLayout {
                            Action {text:"Suggest bay";onClicked:suggest()}
                            Action {
                                property var selectedBay:dataSet.bays.find(b=>b.name===bay)
                                enabled:!!currentDriver && !!selectedBay && selectedBay.free && (!selectedBay.held || selectedBay.held===currentDriver.plate) && !dataSet.records.some(r=>r.active && r.plate===currentDriver.plate)
                                text:!currentDriver?"Register first":!enabled?"Unavailable":"Park in "+bay;primary:true;onClicked:perform("park")}
                        }
                    }
                    ColumnLayout {
                        visible:mode===1;spacing:6
                        Action {text:"Scan ticket QR";onClicked:pick("qr")}
                        Field {id:ticket;placeholderText:"Ticket ID";onTextChanged:{quoted=false;benefit.currentIndex=0}}
                        RowLayout {
                            Action {text:"View ticket";onClicked:perform("ticket")}
                            Action {text:"QR + PDF";onClicked:showCode()}
                        }
                        RowLayout {
                            Note {text:"Exit hour";Layout.fillWidth:true}
                            SpinBox {id:leave;from:1;to:24;value:12;onValueChanged:quoted=false}
                        }
                        ComboBox {
                            id:benefit;Layout.fillWidth:true;model:["Standard rate","Student  /  20% off","Staff  /  10% off"]
                            onCurrentIndexChanged:{quoted=false;if(desk)desk.setDiscount(currentIndex)}
                        }
                        Action {text:"Calculate fee";onClicked:perform("quote")}
                        Item {Layout.fillHeight:true}
                        Heading {text:quoted?quoteInfo.message:currentTicket?(currentTicket.active?currentTicket.plate+"  /  "+currentTicket.space+"  /  In "+currentTicket.start+":00":"Paid RM "+currentTicket.fee.toFixed(2)):"Preview fee to pay";font.pixelSize:16;Layout.fillWidth:true;elide:Text.ElideRight;textFormat:Text.PlainText}
                        RowLayout {
                            Action {text:"Cancel";enabled:quoted;onClicked:perform("cancel")}
                            Action {text:"Pay now";enabled:quoted;primary:true;onClicked:payment.open()}
                        }
                    }
                }
            }
        }
        ColumnLayout {
            visible:page===5;Layout.fillHeight:true;Layout.fillWidth:true;spacing:12
            opacity:0.65+0.35*root.reveal
            transform:Translate {y:9*(1-root.reveal)}
            Rectangle {
                Layout.fillWidth:true;implicitHeight:108;radius:16;color:"#12345a"
                RowLayout {
                    anchors.fill:parent;anchors.margins:20
                    ColumnLayout {
                        Label {text:"Collected today    /    "+receipts.length+" payments";color:"#bcd6ef"}
                        Label {text:"RM "+totalOf(receipts).toFixed(2);color:"#63efd0";font.bold:true;font.pixelSize:27}
                    }
                    Item {Layout.fillWidth:true}
                    Action {text:"Today's CSV";Layout.maximumWidth:144;enabled:receipts.length>0;onClicked:exportRows(receipts)}
                    Action {text:"Back up database";visible:administrator;Layout.maximumWidth:180;onClicked:backupWarning.open()}
                }
            }
            Panel {
                Layout.fillHeight:true;Layout.fillWidth:true
                ColumnLayout {
                    anchors.fill:parent;anchors.margins:18;spacing:10
                    RowLayout {
                        Heading {text:"Open work   /   "+pending.length;Layout.fillWidth:true}
                        Note {text:holds.filter(b=>b.expires-nowSec<=300).length+" holds expire within 5 min"}
                        Action {text:"Active CSV";Layout.maximumWidth:130;enabled:dataSet.occupied>0;onClicked:exportRows(dataSet.records.filter(r=>r.active))}
                    }
                    Field {id:finder;placeholderText:"Find an open ticket or hold by owner, plate, bay or ticket ID"
                        onAccepted:if(matches.length===1)resumeItem(matches[0])
                        onTextChanged:work.positionViewAtBeginning()
                    }
                    ListView {
                        id:work;Layout.fillWidth:true;Layout.fillHeight:true;clip:true;spacing:6;model:root.matches
                        ScrollBar.vertical:ScrollBar {}
                        Note {anchors.centerIn:parent;visible:work.count===0;text:pending.length?"No matching tickets or holds":"All clear. No open tickets or holds."}
                        delegate:Rectangle {
                            required property var modelData
                            width:work.width-12;height:65;radius:10;color:dark?"#102442":"#f0f5fc"
                            RowLayout {
                                anchors.fill:parent;anchors.margins:10;spacing:12
                                Label {text:modelData.space;font.bold:true;color:dark?"#80e8da":"#006f65";Layout.preferredWidth:50}
                                ColumnLayout {
                                    Layout.fillWidth:true
                                    Label {text:modelData.plate;textFormat:Text.PlainText;color:dark?"white":"#142a47";font.bold:true;Layout.fillWidth:true;elide:Text.ElideRight}
                                    Note {text:modelData.owner;Layout.fillWidth:true;elide:Text.ElideRight}
                                }
                                Note {text:modelData.expires?"Hold   /   "+remaining(modelData):modelData.id+"   /   "+modelData.day+"   /   "+modelData.start+":00"}
                                Action {text:modelData.expires?"Manage hold":"Checkout";Layout.maximumWidth:140;onClicked:resumeItem(modelData)}
                            }
                        }
                    }
                }
            }
        }
        Panel {
            visible:page===1||page===2;Layout.fillHeight:true
            opacity:0.65+0.35*root.reveal
            transform:Translate {y:9*(1-root.reveal)}
            ColumnLayout {
                anchors.fill:parent;anchors.margins:20;spacing:12
                RowLayout {
                    Field {id:search;placeholderText:page===1?"Search plate or owner":"Search ticket, plate, space or payment method"}
                    ComboBox {id:historyDays;visible:page===2;model:["All entries","Today","Last 7 days","Last 30 days"];implicitWidth:140}
                    Action {visible:page===2;text:"Export CSV";enabled:rows.length>0;Layout.maximumWidth:110;onClicked:exportRows(rows)}
                    ComboBox {id:statusFilter;visible:page===2;model:["All tickets","Active","Paid"];implicitWidth:140}
                }
                Note {visible:rows.length===0;text:"No matching records."}
                Note {text:rows.length+" records   /   "+(page===2?"Entry date filter    /    RM "+totalOf(rows).toFixed(2)+" paid in selection":"Select a vehicle to locate it")}
                ListView {
                    Layout.fillWidth:true;Layout.fillHeight:true;clip:true;model:rows;spacing:4
                    ScrollBar.vertical:ScrollBar {}
                    delegate: Rectangle {
                        width:ListView.view.width;height:54;radius:8;color:dark?(hover.containsMouse?"#34577a":"#1b3453"):hover.containsMouse?"#e3ebfc":"#f4f7fb"
                        RowLayout {
                            anchors.fill:parent;anchors.margins:12
                            Label {color:ink;text:modelData.plate;textFormat:Text.PlainText;font.bold:true;Layout.preferredWidth:118;elide:Text.ElideRight}
                            Note {Layout.fillWidth:true;elide:Text.ElideRight;text:modelData.owner!==undefined?modelData.owner:modelData.id+"   /   "+modelData.day+"   /   "+modelData.space+"   /   In "+modelData.start+(modelData.active?"":"    /    Out "+modelData.end)}
                            Label {Layout.maximumWidth:245;elide:Text.ElideRight;color:dark?"#78e8ca":"#086c59";text:modelData.kind!==undefined?modelData.kind:modelData.active?"Active":modelData.method+"  /  RM"+modelData.fee.toFixed(2)}
                        }
                        MouseArea {
                            id:hover;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                            onClicked:{
                                if(page===1){mode=0;plate.text=modelData.plate;owner.text=modelData.owner;kind.currentIndex=modelData.kind==="Car"?0:1;mode=0;perform("vehicle")}
                                else{openTicket(modelData.id)}
                                page=0
                            }
                        }
                    }
                }
            }
        }
        Panel {
            visible:page===4;Layout.fillHeight:true
            opacity:0.65+0.35*root.reveal
            transform:Translate {y:9*(1-root.reveal)}
            ColumnLayout {
                anchors.fill:parent;anchors.margins:22;spacing:13
                Heading {text:"Reservation queue"}
                Note {text:holds.length?"Soonest expiry first. Select a hold to park the vehicle or release the bay.":"No active holds. Choose a registered plate and a free bay at the parking desk."}
                ListView {
                    model:holds;Layout.fillWidth:true;Layout.fillHeight:true;clip:true;spacing:8
                    ScrollBar.vertical:ScrollBar {}
                    delegate: Rectangle {
                        width:ListView.view.width;height:68;radius:10;color:dark?"#233c59":"#eff4fa"
                        RowLayout {
                            anchors.fill:parent;anchors.margins:12;spacing:18
                            Heading {text:modelData.name}
                            Note {text:modelData.held;Layout.fillWidth:true;elide:Text.ElideRight}
                            Note {text:"Expires "+Qt.formatTime(new Date(modelData.expires*1000),"hh:mm:ss")}
                            Label {text:remaining(modelData);font.bold:true;color:dark?"#ffcd69":"#8e5000";Layout.preferredWidth:85}
                            Action {text:"Open bay";Layout.maximumWidth:120;onClicked:chooseHold(modelData.name,modelData.held)}
                        }
                    }
                }
            }
        }
        ColumnLayout {
            visible:page===3;Layout.fillHeight:true;spacing:12
            opacity:0.65+0.35*root.reveal
            transform:Translate {y:9*(1-root.reveal)}
            RowLayout {
                Heading {text:"Payment report";Layout.fillWidth:true}
                ComboBox {id:periodBox;model:["All time","Today","Last 7 days","Last 30 days"];implicitWidth:155}
                Action {text:"Export payments";Layout.maximumWidth:175;enabled:sales.length>0;onClicked:exportRows(sales)}
            }
            RowLayout {
                spacing:12
                Repeater {
                    model:["Collected","Paid tickets","Average fee","Average stay"]
                    Panel {
                        implicitHeight:77
                        Column {
                            x:16;anchors.verticalCenter:parent.verticalCenter;spacing:4
                            Note {text:modelData}
                            Heading {
                                color:index===0?(dark?"#7ee4ca":"#097b62"):ink
                                text:["RM "+takings.toFixed(2),sales.length,sales.length?"RM "+(takings/sales.length).toFixed(2):"—",
                                    sales.length?(sales.reduce((n,r)=>n+r.end-r.start,0)/sales.length).toFixed(1)+" h":"—"][index]
                            }
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillHeight:true;spacing:12
                Panel {
                    Layout.preferredWidth:5;Layout.fillHeight:true
                    ColumnLayout {
                        anchors.fill:parent;anchors.margins:17;spacing:10
                        Heading {text:"Daily revenue";font.pixelSize:18}
                        Note {text:"Last 7 calendar days   /   RM";font.pixelSize:13}
                        RowLayout {
                            Layout.fillHeight:true;spacing:5
                            Repeater {
                                model:daily
                                ColumnLayout {
                                    Layout.fillWidth:true;Layout.preferredWidth:1;spacing:6
                                    Item {
                                        Layout.fillHeight:true;Layout.fillWidth:true
                                        Rectangle {
                                            id:bar;width:Math.min(40,parent.width-4);radius:5
                                            anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom
                                            height:Math.max(3,(parent.height-26)*modelData.value*root.reveal/maximumDay)
                                            color:modelData.value===0?(dark?"#486078":"#dbe4f1"):index===6?"#0ba98e":"#4174ef"
                                        }
                                        Note {
                                            anchors.bottom:bar.top;anchors.bottomMargin:4;anchors.horizontalCenter:bar.horizontalCenter
                                            text:modelData.value?modelData.value.toFixed(2):"";font.pixelSize:11;color:ink
                                        }
                                    }
                                    Note {Layout.alignment:Qt.AlignHCenter;text:Qt.formatDate(new Date(modelData.day+"T12:00:00"),"dd MMM");font.pixelSize:11}
                                }
                            }
                        }
                    }
                }
                Panel {
                    Layout.preferredWidth:4;Layout.fillHeight:true
                    ColumnLayout {
                        anchors.fill:parent;anchors.margins:17;spacing:9
                        Heading {text:"Revenue by zone";font.pixelSize:18}
                        Note {text:periodBox.currentText;font.pixelSize:13}
                        Repeater {
                            model:["A","B","C"]
                            ColumnLayout {
                                property real sumPaid:totalOf(sales.filter(r=>r.space[0]===modelData))
                                Layout.fillHeight:true;spacing:5
                                RowLayout {
                                    Note {text:"Zone "+modelData;Layout.fillWidth:true}
                                    Note {text:"RM "+sumPaid.toFixed(2);font.bold:true;color:ink}
                                }
                                Rectangle {
                                    Layout.fillWidth:true;implicitHeight:9;radius:4;color:dark?"#394f67":"#e4edfa"
                                    Rectangle {height:9;radius:4;color:"#0eb498";width:takings?parent.width*sumPaid/takings:0}
                                }
                            }
                        }
                    }
                }
            }
            Panel {
                implicitHeight:86
                RowLayout {
                    anchors.fill:parent;anchors.margins:16;spacing:18
                    Heading {text:"Live bays";font.pixelSize:17}
                    Repeater {
                        model:3
                        ColumnLayout {
                            property var group:dataSet.bays.slice(8*index,8*index+8)
                            Note {text:"Zone "+"ABC"[index]+"    "+group.filter(b=>!b.free).length+"/8 occupied";font.pixelSize:13}
                            RowLayout {
                                Repeater {
                                    model:group
                                    Rectangle {Layout.fillWidth:true;implicitHeight:12;radius:3;color:modelData.held?"#efaf3b":modelData.free?"#19b79b":modelData.type==="Motorcycle"?"#ed7021":"#2874e8"}
                                }
                            }
                        }
                    }
                }
            }
        }
        Rectangle {
            visible:page===0;Layout.fillWidth:true;implicitHeight:44;radius:10;color:ok?"#dee9fb":"#ffe0de"
            opacity:0.65+0.35*root.reveal
            transform:Translate {y:9*(1-root.reveal)}
            Label {anchors.fill:parent;anchors.margins:10;verticalAlignment:Text.AlignVCenter;textFormat:Text.PlainText;text:notice;elide:Text.ElideRight;color:ok?"#153873":"#a22b34"}
        }
    }

    Dialog {
        id:backupWarning;modal:true;anchors.centerIn:parent;width:410
        title:"Save a private database copy?"
        Label {width:parent.width;wrapMode:Text.WordWrap;text:"The unencrypted copy includes accounts and vehicle records. Keep it private in Documents / CampusPark."}
        standardButtons:Dialog.Save | Dialog.Cancel
        onAccepted:{exportResult.text=desk.backupDatabase();exportDialog.open()}
    }

    Rectangle {
        id:intro;anchors.fill:parent;z:100;visible:opacity>0 && !signedIn
        gradient:Gradient {GradientStop {position:0;color:"#0a1930"} GradientStop {position:1;color:"#153a56"}}
        Column {
            anchors.centerIn:parent;spacing:16
            Label {anchors.horizontalCenter:parent.horizontalCenter;text:"Campus<font color='#54dfc0'>Park</font>";color:"white";font.pixelSize:56;font.bold:true}
            Label {anchors.horizontalCenter:parent.horizontalCenter;text:"U N I V E R S I T Y    P A R K I N G";font.pixelSize:13;color:"#b4d2e7"}
            Rectangle {
                width:420;height:46;radius:10;color:"#0b2039";clip:true
                Row {y:22;spacing:14;Repeater {model:14;Rectangle {width:17;height:2;color:"#68839c"}}}
                VehicleIcon {
                    y:11;scale:1.3
                    NumberAnimation on x {from:-50;to:475;duration:1450;easing.type:Easing.InOutQuad}
                }
            }
        }
        Label {anchors.bottom:parent.bottom;anchors.bottomMargin:32;anchors.horizontalCenter:parent.horizontalCenter;text:"Click to skip";color:"#bad7ee"}
        MouseArea {anchors.fill:parent;onClicked:{opening.stop();intro.opacity=0}}
        SequentialAnimation {
            id:opening;running:true
            PauseAnimation {duration:1350}
            NumberAnimation {target:intro;property:"opacity";to:0;duration:220}
        }
    }

    Popup {
        id:guide;modal:true;anchors.centerIn:parent;width:760;height:408;padding:26
        background:Rectangle {radius:22;color:"#0c203b"}
        ColumnLayout {
            anchors.fill:parent;spacing:14
            RowLayout {
                Label {text:"Bay guide";font.pixelSize:26;font.bold:true;color:"white";Layout.fillWidth:true}
                Label {text:dataSet.available+" free    /    "+holds.length+" held";color:"#69efd1"}
                Action {text:"Close";Layout.maximumWidth:80;onClicked:guide.close()}
            }
            Repeater {
                model:3
                Rectangle {
                    required property int index
                    property var localBays:dataSet.bays.slice(index*8,index*8+8)
                    property var vacant:localBays.filter(b=>b.free&&!b.held)
                    Layout.fillWidth:true;Layout.fillHeight:true;radius:13;color:"#193553"
                    RowLayout {
                        anchors.fill:parent;anchors.margins:14;spacing:12
                        Column {
                            Layout.preferredWidth:165
                            Label {text:"Zone "+"ABC"[index]+"    /    "+vacant.length+" free";font.bold:true;color:"white"}
                            Label {text:["Cars preferred","Shared","Motorcycles preferred"][index];color:"#adc8e3";font.pixelSize:13}
                        }
                        Repeater {
                            model:localBays
                            Rectangle {
                                Layout.fillWidth:true;implicitHeight:34;radius:6
                                color:modelData.held?"#ffc76c":modelData.free?"#68e6c1":modelData.type==="Motorcycle"?"#ffaa72":"#87beff"
                                Label {anchors.centerIn:parent;text:modelData.name.slice(1);font.bold:true;color:"#102344"}
                                scale:hit.containsMouse && hit.enabled && motion?1.1:1
                                Glide on scale {}
                                MouseArea {id:hit;anchors.fill:parent;hoverEnabled:true;enabled:modelData.free&&!modelData.held
                                    cursorShape:Qt.PointingHandCursor
                                    onClicked:{bay=modelData.name;navigate(0);mode=0;quoted=false;notice="Selected "+bay;ok=true;guide.close()}
                                }
                            }
                        }
                        Rectangle {
                            implicitWidth:66;implicitHeight:8;radius:4;color:"#0e213a"
                            Rectangle {width:parent.width*vacant.length/8;height:8;radius:4;color:"#69efd1";Glide on width {}}
                        }
                    }
                }
            }
            RowLayout {
                Label {text:"Pick a green bay    /    Amber held    /    Red occupied";color:"#c7d9ec";Layout.fillWidth:true}
                Action {text:sharing?"Stop Flutter feed":"Start Flutter feed";primary:true;Layout.maximumWidth:180;onClicked:{sharing=!sharing;broadcast()}}
            }
        }
    }
}
