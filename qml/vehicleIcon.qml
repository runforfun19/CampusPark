import QtQuick

Canvas {
    width: 36
    height: 24
    property bool bike: false
    Accessible.name: bike ? "Motorcycle" : "Car"
    onBikeChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onPaint: {
        const c = getContext("2d")
        c.reset()
        c.scale(width / 72, height / 48)
        const ink = "#142842"
        function wheel(x, r) {
            for (let pair of [[r,ink],[r*0.56,"#e2ebfa"],[r*0.24,ink]]) {
                c.beginPath()
                c.arc(x,34,pair[0],0,Math.PI*2)
                c.fillStyle=pair[1]
                c.fill()
            }
        }
        function path(points, color, thickness) {
            c.beginPath()
            c.moveTo(points[0],points[1])
            for(let i=2;i<points.length;i+=2) c.lineTo(points[i],points[i+1])
            c.lineJoin="round"
            c.lineCap="round"
            c.lineWidth=thickness || 2
            c.strokeStyle=thickness ? color : ink
            if(!thickness) { c.closePath(); c.fillStyle=color; c.fill() }
            c.stroke()
        }
        if (bike) {
            wheel(14,12)
            wheel(58,12)
            path([14,34,34,34,48,18,26,22,14,34],ink,4)
            path([58,34,44,6,37,6],ink,4)
            path([4,12,28,17,33,24,16,22],"#ff802e")
            path([22,21,36,12,47,15,42,25,32,33],"#ff802e")
            path([48,12,56,10,57,18,51,19],"#fff3b1")
            path([8,12,25,15],ink,4)
        } else {
            path([3,33,3,20,12,18,22,7,41,7,54,18,66,21,69,33],"#2964ee")
            path([17,18,24,10,31,10,31,18],"#c8eeff")
            path([35,10,40,10,50,18,35,18],"#c8eeff")
            c.fillStyle="#fff5ac"
            c.fillRect(59,23,7,4)
            wheel(17,9)
            wheel(54,9)
        }
    }
}
