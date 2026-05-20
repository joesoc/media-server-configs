<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
<xsl:output method="html" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>
    <!--<xsl:variable name="timeZero" select="/output/results/track/record/timestamp/startTime"/>-->
    <xsl:variable name="timeZero">
        <xsl:choose>
          <xsl:when test="/output/results/track[@type='ProxyData,UUIDData']/record/ProxyAndUUIDData/proxy[contains(@mimeType,'video')]/../../timestamp/startTime">
            <xsl:value-of select="/output/results/track[@type='ProxyData,UUIDData']/record/ProxyAndUUIDData/proxy[contains(@mimeType,'video')]/../../timestamp/startTime"/>
          </xsl:when>
          <xsl:otherwise>
              <xsl:value-of select="/output/metadata/session/startTime"/>
          </xsl:otherwise>
        </xsl:choose>
    </xsl:variable>

    <xsl:template match="/output">

    <xsl:variable name="videoFile">
        <xsl:choose>
            <xsl:when test="/output/results/track[@type='ProxyData,UUIDData']/record/ProxyAndUUIDData/proxy[contains(@mimeType,'video')]/@name != ''">
                <xsl:value-of select="/output/results/track[@type='ProxyData,UUIDData']/record/ProxyAndUUIDData/proxy[contains(@mimeType,'video')]/@name"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="/output/metadata/session/source"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:variable>

   <html>
    <head>
        <xsl:call-template name="style"/>
        <xsl:call-template name="javaScript"/>
    </head>
    <body onload="doHighlight();">
        <table width="100%" height="25" border="0" cellpadding="0" cellspacing="0" bgcolor="#3B6EA1">
            <tr>
                <td width="100%" height="25" style="font-size:10px; color:#eeeeee">
                    <div style="position: relative; left:25px;"><b>Video Title: </b> <span style="font-size:12px"><xsl:value-of select="$videoFile"/> </span>
                    </div>
                </td>
            </tr>
        </table>
        <div style="position:relative;left:5px;top:5px;height:358px;width:325px;">
            <object id="mediaplayer" width="640" height="614" classid="CLSID:6BF52A52-394A-11d3-B153-00C04F79FAA6" codebase="http://activex.microsoft.com/activex/controls/mplayer/en/nsmp2inf.cab#Version=6,4,7,1112" standby="Loading Microsoft Windows Media Player components..." type="application/x-oleobject" align="middle">
                <param name="URL" value="{$videoFile}"/>
                <param name="stretchToFit" value="true"/>
                <param name="uiMode" value="full"/>
                <param name="invokeURLs" value="False"/>
                <param name="autostart" value="true"/>
                <embed id="mediaplayer2" src="{$videoFile}" type="application/x-mplayer2" name="MediaxPlayer1" width="640" height="614" autosize="1" animationatstart="0" stretchtofit="true" autoStart="true">
                </embed>
            </object>

            <div style="position:absolute;left:695px;top:0px;height:613px;width:675px;border-width:1;border-color:#3B6EA1;border-style: solid;">
                <div style="position:absolute;left:0px;top:0px;height:20px;width:675px;background-color:#3B6EA1;z-index:10;">
                    <input id="stopHighlighting" type="checkbox"/><span style="color:#E0EDF9;font-size:10px;font-weight:bold">Stop Highlighting</span>
                </div>
                <div id="trans" class="text_12px" style="border:5;border-color:#3B6EA1;text-decoration:none;position:relative;top:20px;left:0px;width:675px;height:593px;overflow:scroll;overflow-x:auto;background-color:#FFFFFF;">         
                    <xsl:apply-templates select="results/track/record"/>
                </div>
            </div>
        </div>
    </body>
    </html>

    </xsl:template>

    <xsl:template match="track/record">
        <a style="backgroundColor:#FFFFFF" id="p{timestamp/startTime - $timeZero}" href="#" onClick="setTranscriptPosition({timestamp/startTime - $timeZero});return false">
        <xsl:apply-templates/>
        </a>
        <script language="JavaScript">
            textTimeArray[n1] = "<xsl:value-of select="timestamp/startTime - $timeZero"/>";
            n1++;
        </script>
    </xsl:template>

    <xsl:template match="AndOperationData">
        <br/>
        <xsl:apply-templates select="record0"/><xsl:apply-templates select="record1"/>
        <br/>
    </xsl:template>

    <xsl:template match="OrOperationData">
        <br/>
        <xsl:apply-templates/>
        <br/>
    </xsl:template>

    <xsl:template match="record0">
        <xsl:apply-templates/>
    </xsl:template>

    <xsl:template match="record1">
        <xsl:apply-templates/>
    </xsl:template>

    <xsl:template match="BarcodeResult|BarcodeResultAndImage|OCRResult|OCRResultAndImage">
        <br/><xsl:value-of select="text"/><xsl:text disable-output-escaping="yes"> </xsl:text>
    </xsl:template>

    <xsl:template match="ClothingResult|ClothingResultAndImage">
        <br/><xsl:text>Clothing Detected - Region: (</xsl:text><xsl:value-of select="region/left"/><xsl:text>,</xsl:text><xsl:value-of select="region/top"/><xsl:text>,</xsl:text><xsl:value-of select="region/width"/><xsl:text>,</xsl:text><xsl:value-of select="region/height"/><xsl:text>)</xsl:text><xsl:text disable-output-escaping="yes"> </xsl:text>
    </xsl:template>

    <xsl:template match="ColorClusterResult">
        <br/><xsl:text>Colorspace: </xsl:text><xsl:value-of select="colorspace"/>
        <xsl:for-each select="cluster">
        <xsl:text> - {</xsl:text><xsl:value-of select="color"/>
        <xsl:text>, </xsl:text><xsl:value-of select="proportion"/><xsl:text>}</xsl:text>
        </xsl:for-each>
    </xsl:template>

    <!-- time,uuid -->
    <xsl:template match="ColorClusterImage">
        <br/><xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
    </xsl:template>

    <xsl:template match="DemographicsResult|DemographicsResultAndImage">
        <br/><xsl:text>Age: </xsl:text><xsl:value-of select="age"/>
        <xsl:text> gender: </xsl:text><xsl:value-of select="gender"/>
        <xsl:text> ethnicity: </xsl:text><xsl:value-of select="ethnicity"/>
    </xsl:template>

    <!-- time,identifier,database,confidence,error -->
    <xsl:template match="EnrollResult|EnrollResultAndImage">
        <br/><xsl:text>Identifier: </xsl:text><xsl:value-of select="identity/identifier"/>
        <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
        <xsl:text> Error: </xsl:text><xsl:value-of select="error"/>
    </xsl:template>

    <xsl:template match="FaceResult|FaceResultAndImage">
        <br/><xsl:text>Face Detected - Region: (</xsl:text><xsl:value-of select="face/region/left"/><xsl:text>,</xsl:text><xsl:value-of select="face/region/top"/><xsl:text>,</xsl:text><xsl:value-of select="face/region/width"/><xsl:text>,</xsl:text><xsl:value-of select="face/region/height"/><xsl:text>)</xsl:text>
    </xsl:template>

    <xsl:template match="FaceRecognitionResult|FaceRecognitionResultAndImage|ObjectRecognitionResult|ObjectRecognitionResultAndImage|VehicleModelResult|VehicleModelResultAndImage">
        <xsl:if test="identity/identifier">
            <br/><xsl:text>Identifier: </xsl:text><xsl:value-of select="identity/identifier"/>
            <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="identity/confidence"/>
        </xsl:if>
    </xsl:template>

    <xsl:template match="FaceStateResult|FaceStateResultAndImage">
        <br/><xsl:text>Expression: </xsl:text><xsl:value-of select="expression"/>
        <xsl:text> eyesopen: </xsl:text><xsl:value-of select="eyesopen"/>
        <xsl:text> spectacles: </xsl:text><xsl:value-of select="spectacles"/>
    </xsl:template>

    <xsl:template match="ImageClassificationResult|ImageClassificationResultAndImage|ObjectClassRecognitionResult|ObjectClassRecognitionResultAndImage">
        <br/><xsl:text>Identifier: </xsl:text><xsl:value-of select="classification/identifier"/>
        <xsl:text> confidence: </xsl:text><xsl:value-of select="classification/confidence"/>
    </xsl:template>

    <xsl:template match="ImageComparisonResult|ImageComparisonResultAndImage">
        <br/><xsl:text>Identifier: </xsl:text><xsl:value-of select="identity/identifier"/>
        <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
        <xsl:text> ImageLabel: </xsl:text><xsl:value-of select="identity/imagelabel"/>

        <xsl:for-each select="changedRegion">
            <xsl:text> changedRegion[</xsl:text><xsl:value-of select="position()"/><xsl:text>]: </xsl:text><xsl:apply-templates select="."/>    
            <xsl:if test="position() &lt; last()">
                <xsl:text>,</xsl:text>
            </xsl:if>
        </xsl:for-each>
    </xsl:template>

    <xsl:template match="changedRegion">
        <xsl:text>{</xsl:text>
        <xsl:value-of select="region/left"/>
        <xsl:text>,</xsl:text>
        <xsl:value-of select="region/top"/>
        <xsl:text>,</xsl:text>
        <xsl:value-of select="region/width"/>
        <xsl:text>,</xsl:text>
        <xsl:value-of select="region/height"/>
        <xsl:text>,</xsl:text>
        <xsl:value-of select="score"/>
        <xsl:text>}</xsl:text>
    </xsl:template>

    <xsl:template match="KeyFrameData|KeyFrameDataAndImage">
        <br/><xsl:text disable-output-escaping="yes">Keyframe </xsl:text>
    </xsl:template>

    <xsl:template match="NumberPlateResult|NumberPlateResultAndImage">
        <xsl:apply-templates select="numberplate"/>
    </xsl:template>

    <xsl:template match="numberplate">
        <br/><b><xsl:text>Plate: </xsl:text></b>
            <xsl:value-of select="subread"/>
        <xsl:text></xsl:text>
            <xsl:value-of select="plateread"/>
        <b><xsl:text> - Country: </xsl:text></b>
            <xsl:value-of select="country"/>
        <b><xsl:text> - State: </xsl:text></b>
            <xsl:value-of select="state"/>
        <b><xsl:text> - Plate Code: </xsl:text></b>
            <xsl:value-of select="platetypecode"/>
        <b><xsl:text> - Score: </xsl:text></b>
            <xsl:value-of select="score"/>
        <!--<b><xsl:text> - Unformatted Read: </xsl:text></b>
            <xsl:value-of select="unformattedread"/>
        <b><xsl:text> - Min char height: </xsl:text></b>
            <xsl:value-of select="mincharheight"/>
        <b><xsl:text> - Max char height: </xsl:text></b>
            <xsl:value-of select="maxcharheight"/>
        <b><xsl:text> - Number frames read: </xsl:text></b>
            <xsl:value-of select="numreadframes"/>-->
    </xsl:template>

    <xsl:template match="SceneAnalysisResult|SceneAnalysisResultAndImage">
        <br/><xsl:text>Category: </xsl:text><xsl:value-of select="object/alarm/category"/>
        <xsl:text> Score: </xsl:text><xsl:value-of select="object/alarm/score"/>
        <xsl:text> Center: (</xsl:text><xsl:value-of select="object/centre/x"/><xsl:text>,</xsl:text><xsl:value-of select="object/centre/y"/><xsl:text>)</xsl:text>
        <xsl:text> Velocity: (</xsl:text><xsl:value-of select="object/velocity/x"/><xsl:text>,</xsl:text><xsl:value-of select="object/velocity/y"/><xsl:text>)</xsl:text>
        <xsl:text> Duration: </xsl:text><xsl:value-of select="object/duration"/>
        <xsl:text> Timeinroi: </xsl:text><xsl:value-of select="object/timeinroi"/>
        <xsl:text> Size: </xsl:text><xsl:value-of select="object/size"/>
    </xsl:template>

    <xsl:template match="SpeakerIdResult">
        <br/><xsl:text>Speaker name: </xsl:text><xsl:value-of select="speakerName"/>
        <xsl:text> gender: </xsl:text><xsl:value-of select="gender"/>
    </xsl:template>

    <xsl:template match="SpeechToTextResult">
        <xsl:value-of select="text"/><xsl:text disable-output-escaping="yes"> </xsl:text>
    </xsl:template>

    <xsl:template match="TextDetectionResult|TextDetectionResultAndImage">
        <br/><xsl:text>Text Detected - Region: (</xsl:text><xsl:value-of select="region/left"/><xsl:text>,</xsl:text><xsl:value-of select="region/top"/><xsl:text>,</xsl:text><xsl:value-of select="region/width"/><xsl:text>,</xsl:text><xsl:value-of select="region/height"/><xsl:text>)</xsl:text>
    </xsl:template>

    <!--DO NOTHING-->
    <xsl:template match="timestamp"/>
    <xsl:template match="trackname"/>
    <xsl:template match="ProxyAndUUIDData"/>
    <xsl:template match="*[substring(name(), string-length(name()) -4) = 'Event']"/>

    <xsl:template name="style">
        <style>
            body {
              font-family: Verdana, Arial, Helvetica, sans-serif;
              color: #000000;
              margin: 0;
            }

            input {
              text-decoration: none;
              font-weight: normal;
              font-size: 13px;
            }

            select {
              text-decoration: none;
              font-weight: normal;
              font-size: 13px;
            }

            option {
              text-decoration: none;
              font-weight: normal;
              font-size: 13px;
            }

            textarea {
              text-decoration: none;
              font-weight: normal;
              font-size: 13px;
            }

            .stdButton {
              width: 95px;
            }

            .b {
              border-width: 1px;
              border-style: outset;
              border-bottom-color: #16396b;
              border-right-color: #16396b;
              border-top-color: #a1bad2;
              border-left-color: #a1bad2;
              background-color: #3b6ea1;
              font-size: 11px;
              font-weight: bold;
              color: #b3d0ec;
              text-transform: uppercase;
              padding-top: 2px;
              padding-bottom: 2px;
              cursor:hand; cursor:pointer;
              letter-spacing: 0.03cm;
            }

            .text_12px {
              font-size: 12px;
            }
            a {
              text-decoration: none;
            }

            a:hover {
              text-decoration: underline;
            }

            a:link {
              color: blue;
            }

        </style>
    </xsl:template>
    
    <xsl:template name="javaScript">

        <script language="JavaScript">

            var textTimeArray = new Array();
            var n1 = 0;
            var lastAnchor = "";
            var lastPos = 0;
            var lastEntry = 0;
            var videoInMsec = -1;

            var currentEntry = 0;
            var editTranscriptPosition = 0;

            var i = 0;
            function doHighlight()
            {

            var currentAnchor = "";

            if (!document.getElementById("stopHighlighting").checked)
            {
                var startPos = 0;
                var playerPos = 0;

                if (parent.getPosition != null)
                {
                    playerPos = parent.getPosition() * 1000;
                }

                if (textTimeArray[lastPos] &lt; playerPos)
                {
                startPos = lastPos;
                }

                for (i = startPos; i &lt; textTimeArray.length; i++)
                {
                if (textTimeArray[i] > playerPos)
                {
                    break;
                }
                }

                if (i &lt; textTimeArray.length &amp;&amp; i > 0)
                {

                currentAnchor = document.getElementById("p" + textTimeArray[i-1]);
                currentAnchor.style.backgroundColor="#FF9900";
                trans.scrollTop = currentAnchor.offsetTop;
                lastPos = i-1;
                }
                editTranscriptPosition = textTimeArray[i-1];
            }

            if (lastAnchor != "" &amp;&amp; lastAnchor != currentAnchor)
            {
                if (lastAnchor != undefined)
                lastAnchor.style.backgroundColor="#FFFFFF";
            }

            lastAnchor = currentAnchor;
            // check for player loading.

                setTimeout("doHighlight();", 100);

            }
        function setTranscriptPosition(pos)
        {
            var newPos = pos/1000;

            if (window.inTimeOffsetMsec != null)
            {
                newPos -= inTimeOffsetMsec;
            }

            top.setPosition(newPos);
        }


           
           function setPosition(pos)
           {
               if (pos != 0) {
                   pos /= 1000;
               }

                if (navigator.appName == 'Netscape')
                {
                    document.getElementById("mediaplayer2").controls.play();
                    document.getElementById("mediaplayer2").controls.currentPosition = pos;
                }

                else
                {
                    document.mediaplayer.Controls.play();
                    document.mediaplayer.Controls.currentPosition = pos;
                }
                //pausePlayer();

               return false;
           }

            function getPosition()
            {
                try
                {

                if (navigator.appName == 'Netscape')
                {
                    return (document.getElementById("mediaplayer2").controls.currentPosition * 1000);

                }
                else
                {

                    return (document.mediaplayer.Controls.currentPosition * 1000);
                }


                }
                catch(e)
                {
                    return 0;
                }
            }
            
            function pausePlayer()
            {
                try
                {
                    document.mediaplayer.Controls.pause();
                }
                catch(e)
                {
                    return 0;
                }
            }

            </script>
    </xsl:template>

</xsl:stylesheet>
