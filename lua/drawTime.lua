
function draw(record)
    local timeformat = "%d/%m/%Y %H:%M:%S"
    local totalseconds = record.timestamp.startTime//1000000
    local left = 0
    local top = 0
    local height = 50 
    drawText(os.date(timeformat, totalseconds), left, top, "arial", height, rgb(255, 255, 0))--yellow text
    --drawText(os.date(timeformat, timeVal), left, top, "arial", height, rgb(255, 255, 0), rgb(0, 0, 255))--yellow text on blue background
end
