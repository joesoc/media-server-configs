<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
    <xsl:output method="text" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>
    <xsl:strip-space elements="*" />

    <!-- Split a colour ("12 34 56") to CSV ("12,34,56") -->
    <xsl:template name="listToCSV">
        <xsl:param name="string"/>
        <xsl:param name="delimiter" select="' '"/>
        <xsl:choose>
            <xsl:when test="contains($string, $delimiter)">
                <xsl:value-of select="substring-before($string, $delimiter)"/>
                <xsl:text>,</xsl:text>
                <xsl:call-template name="listToCSV">
                    <xsl:with-param name="string" select="substring-after($string, $delimiter)"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$string"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- Replace all occurences of a pattern within a string -->
    <xsl:template name="replaceAll">
        <xsl:param name="replace"/>
        <xsl:param name="with"/>
        <xsl:param name="in"/>
        <xsl:choose>
            <xsl:when test="contains($in,$replace)">
                <xsl:value-of select="substring-before($in,$replace)"/>
                <xsl:value-of select="$with"/>
                <xsl:call-template name="replaceAll">
                    <xsl:with-param name="replace" select="$replace"/>
                    <xsl:with-param name="with" select="$with"/>
                    <xsl:with-param name="in" select="substring-after($in,$replace)"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$in"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- Quote a text string so that it may contain commas -->
    <xsl:template name="quoteText">
        <xsl:param name="string"/>
        <xsl:text>&#39;</xsl:text>
        <xsl:call-template name="replaceAll">
            <xsl:with-param name="replace">&#39;</xsl:with-param>
            <xsl:with-param name="with">\&#39;</xsl:with-param>
            <xsl:with-param name="in">
                <xsl:call-template name="replaceAll">
                    <xsl:with-param name="replace">\</xsl:with-param>
                    <xsl:with-param name="with">\\</xsl:with-param>
                    <xsl:with-param name="in" select="$string"/>
                </xsl:call-template>
            </xsl:with-param>
        </xsl:call-template>
    <xsl:text>&#39;</xsl:text>
    </xsl:template>

    <xsl:template match="importantRecord" />
    <xsl:template match="text()" />

    <xsl:template match="records">
        <xsl:apply-templates select="/*"></xsl:apply-templates>
    </xsl:template>

    <!-- time,uuid,{BOUNDING BOX}
             BOUNDING BOX=left,top,width,height
      -->
    <xsl:template match="AlertPathResult|AlertPathResultAndImage|AlertRegionResult|AlertRegionResultAndImage|AlertStationaryResult|AlertStationaryResultAndImage|TripWiresResult|TripWiresResultAndImage|">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/left"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/top"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/width"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/height"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,category,confidence -->
    <xsl:template match="AudioCategorizeResult|AudioCategorizeResultAndAudio">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="category"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:value-of select="confidence"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,identifier,score -->
    <xsl:template match="AudioMatchResult">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:value-of select="recognitionOffset"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="identity/identifier"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:value-of select="identity/confidence"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="pack"/>
        </xsl:call-template><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,text,confidence,{BOUNDING BOX}
             BOUNDING BOX=left,top,width,height
      -->
    <xsl:template match="BarcodeResult|BarcodeResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="text"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:value-of select="region/left"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/top"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/width"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/height"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,type,{BOUNDING BOX}
             BOUNDING BOX=left,top,width,height
      -->
    <xsl:template match="ClothingResult|ClothingResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:value-of select="parentID"/><xsl:text>,</xsl:text>
        <xsl:value-of select="regiontype"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/left"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/top"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/width"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/height"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,colorspace,{colorclusterToCSV,proportion} -->
    <xsl:template match="ColorClusterResult">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:value-of select="colorspace"/><xsl:text>,</xsl:text>
        <xsl:for-each select="cluster">
        <xsl:text>{</xsl:text>
        <xsl:call-template name="listToCSV">
            <xsl:with-param name="string" select="color"/>
        </xsl:call-template>
        <xsl:text>,</xsl:text><xsl:value-of select="proportion"/><xsl:text>}</xsl:text>
        <xsl:if test="position() &lt; last()">
            <xsl:text>,</xsl:text>
        </xsl:if>
        </xsl:for-each><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid -->
    <xsl:template match="ColorClusterImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,age,gender,ethnicity -->
    <xsl:template match="DemographicsResult|DemographicsResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:value-of select="age"/><xsl:text>,</xsl:text>
        <xsl:value-of select="gender"/><xsl:text>,</xsl:text>
        <xsl:value-of select="ethnicity"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,identifier,database,error -->
    <xsl:template match="EnrollResult|EnrollResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="identity/identifier"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="identity/database"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="imagelabel"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="error"/>
        </xsl:call-template><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,{BOUNDING BOX},{ELLIPSE}
             BOUNDING BOX=left,top,width,height
             ELLIPSE=x,y,a,b
      -->
    <xsl:template match="FaceResult|FaceResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>

        <xsl:value-of select="face/region/left"/><xsl:text>,</xsl:text>
        <xsl:value-of select="face/region/top"/><xsl:text>,</xsl:text>
        <xsl:value-of select="face/region/width"/><xsl:text>,</xsl:text>
        <xsl:value-of select="face/region/height"/><xsl:text>,</xsl:text>

        <xsl:value-of select="face/ellipse/center/x"/><xsl:text>,</xsl:text>
        <xsl:value-of select="face/ellipse/center/y"/><xsl:text>,</xsl:text>
        <xsl:value-of select="face/ellipse/a"/><xsl:text>,</xsl:text>
        <xsl:value-of select="face/ellipse/b"/><xsl:text>,</xsl:text>
        <xsl:value-of select="face/ellipse/angle"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,name,identifier,database,confidence -->
    <xsl:template match="FaceRecognitionResult|FaceRecognitionResultAndImage">
        <xsl:if test="identity/identifier">
            <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
            <xsl:value-of select="id"/><xsl:text>,</xsl:text>
            <xsl:call-template name="quoteText">
                <xsl:with-param name="string" select="identity/identifier"/>
            </xsl:call-template><xsl:text>,</xsl:text>
            <xsl:call-template name="quoteText">
                <xsl:with-param name="string" select="identity/database"/>
            </xsl:call-template><xsl:text>,</xsl:text>
            <xsl:value-of select="identity/confidence"/><xsl:text>&#10;</xsl:text>
        </xsl:if>
    </xsl:template>

    <!-- time,uuid,expression,eyesopen,spectacles -->
    <xsl:template match="FaceStateResult|FaceStateResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:value-of select="expression"/><xsl:text>,</xsl:text>
        <xsl:value-of select="eyesopen"/><xsl:text>,</xsl:text>
        <xsl:value-of select="spectacles"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,identifier,confidence -->
    <xsl:template match="ImageClassificationResult|ImageClassificationResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="classification/identifier"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:value-of select="confidence"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,identifier,database,confidence, {CHANGEDREGION}
             CHANGEDREGION = n * {left,top,width,height, score}
      -->
    <xsl:template match="ImageComparisonResult|ImageComparisonResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="identity/identifier"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="identity/database"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:for-each select="changedRegion">
            <xsl:apply-templates select="."/>
            <xsl:if test="position() &lt; last()">
                <xsl:text>,</xsl:text>
            </xsl:if>
        </xsl:for-each>
        <xsl:text>&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="changedRegion">
        <xsl:value-of select="region/left"/>
        <xsl:text>,</xsl:text>
        <xsl:value-of select="region/top"/>
        <xsl:text>,</xsl:text>
        <xsl:value-of select="region/width"/>
        <xsl:text>,</xsl:text>
        <xsl:value-of select="region/height"/>
        <xsl:text>,</xsl:text>
        <xsl:value-of select="score"/>
    </xsl:template>

    <!-- time,uuid,text -->
    <xsl:template match="ImageDescriptionResult|ImageDescriptionResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="text"/>
        </xsl:call-template><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,identifier,database,confidence -->
    <xsl:template match="ImageHashResult">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="identity/identifier"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="identity/database"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:value-of select="identity/confidence"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid -->
    <xsl:template match="KeyFrameData|KeyFrameDataAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,language,confidence -->
    <xsl:template match="LanguageIdResult|LanguageIdResultAndAudio">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="language"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:value-of select="score"/><xsl:text>,</xsl:text>
        <xsl:value-of select="confidence"/><xsl:text>,</xsl:text>
        <xsl:value-of select="rank"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,{terms} -->
    <xsl:template match="NewsSegmentationResult">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:value-of select="type"/><xsl:text>,{</xsl:text>
        <xsl:for-each select="terms">
            <xsl:value-of select="term/text"/>
            <xsl:if test="position() &lt; last()">
                <xsl:text>,</xsl:text>
            </xsl:if>
        </xsl:for-each><xsl:text>}&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,plateread,platetype,score,subread,state,vehicletype -->
    <xsl:template match="NumberPlateResult|NumberPlateResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:apply-templates select="numberplate"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="numberplate">
        <xsl:value-of select="plateread"/><xsl:text>,</xsl:text>
        <xsl:value-of select="platetype"/><xsl:text>,</xsl:text>
        <xsl:value-of select="score"/><xsl:text>,</xsl:text>
        <xsl:value-of select="subread"/><xsl:text>,</xsl:text>
        <xsl:value-of select="state"/><xsl:text>,</xsl:text>
        <xsl:value-of select="vehicletype"/>
    </xsl:template>

    <!-- time,uuid,identifier,confidence,{BOUNDING BOX}
             BOUNDING BOX=left,top,width,height
      -->
    <xsl:template match="ObjectClassRecognitionResult|ObjectClassRecognitionResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="classification/identifier"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:value-of select="classification/confidence"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/left"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/top"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/width"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/height"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,identifier,database,confidence,{POLYGON}
             POLYGON=4*{x,y}
      -->
    <xsl:template match="ObjectRecognitionResult|ObjectRecognitionResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="identity/identifier"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="identity/database"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:value-of select="identity/confidence"/><xsl:text>,</xsl:text>

        <xsl:for-each select="boundary/point">
            <xsl:value-of select="x"/><xsl:text>,</xsl:text>
            <xsl:value-of select="y"/>
            <xsl:if test="position() &lt; last()">
                <xsl:text>,</xsl:text>
            </xsl:if>
        </xsl:for-each><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,text,confidence,{BOUNDING BOX}
             BOUNDING BOX=left,top,width,height
      -->
    <xsl:template match="OCRResult|OCRResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="text"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:value-of select="confidence"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/left"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/top"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/width"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/height"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,{BOUNDING BOX}
             BOUNDING BOX=left,top,width,height
      -->
    <xsl:template match="PersistentChangeDetectionResult|PersistentChangeDetectionResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/left"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/top"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/width"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/height"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,text -->
    <xsl:template match="PunctuateSpeechData">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
          <xsl:with-param name="string" select="text"/>
        </xsl:call-template><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,category,score,centreX,centreY,velocityX,velocityY,duration,timeinroi,size -->
    <xsl:template match="SceneAnalysisResult|SceneAnalysisResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:value-of select="object/alarm/category"/><xsl:text>,</xsl:text>
        <xsl:value-of select="object/alarm/score"/><xsl:text>,</xsl:text>
        <xsl:value-of select="object/centre/x"/><xsl:text>,</xsl:text>
        <xsl:value-of select="object/centre/y"/><xsl:text>,</xsl:text>
        <xsl:value-of select="object/velocity/x"/><xsl:text>,</xsl:text>
        <xsl:value-of select="object/velocity/y"/><xsl:text>,</xsl:text>
        <xsl:value-of select="object/object/duration"/><xsl:text>,</xsl:text>
        <xsl:value-of select="object/timeinroi"/><xsl:text>,</xsl:text>
        <xsl:value-of select="object/size"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,text,confidence -->
    <xsl:template match="SpeechToTextResult">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="text"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:value-of select="confidence"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,speakerName,gender,confidence -->
    <xsl:template match="SpeakerIdResult">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="speakerName"/>
        </xsl:call-template><xsl:text>,</xsl:text>
        <xsl:value-of select="gender"/><xsl:text>,</xsl:text>
        <xsl:value-of select="identity/confidence"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,confidence,{BOUNDING BOX}
             BOUNDING BOX=left,top,width,height
      -->
    <xsl:template match="TextDetectionResult|TextDetectionResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:value-of select="confidence"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/left"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/top"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/width"/><xsl:text>,</xsl:text>
        <xsl:value-of select="region/height"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,text -->
    <xsl:template match="TextSegmentationData">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="text"/>
        </xsl:call-template><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,red -->
    <xsl:template match="TrafficLightResult">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="red"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,uuid,identifier,database,confidence -->
    <xsl:template match="VehicleModelResult|VehicleModelResultAndImage">
        <xsl:if test="identity/identifier">
            <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
            <xsl:value-of select="id"/><xsl:text>,</xsl:text>
            <xsl:call-template name="quoteText">
                <xsl:with-param name="string" select="identity/identifier"/>
            </xsl:call-template>
            <xsl:text>,</xsl:text>
            <xsl:call-template name="quoteText">
                <xsl:with-param name="string" select="identity/database"/>
            </xsl:call-template><xsl:text>,</xsl:text>
            <xsl:value-of select="identity/confidence"/><xsl:text>&#10;</xsl:text>
        </xsl:if>
    </xsl:template>

    <!-- time,uuid,transition -->
    <xsl:template match="VideoSegmentationResult|VideoSegmentationResultAndImage">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:value-of select="id"/><xsl:text>,</xsl:text>
        <xsl:value-of select="transition"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <!-- time,text,confidence -->
    <xsl:template match="ProxyAndUUIDData">
        <xsl:value-of select="../timestamp/startTime"/><xsl:text>,</xsl:text>
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="proxy/@name"/>
        </xsl:call-template><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="proxy">
        <xsl:call-template name="quoteText">
            <xsl:with-param name="string" select="@name"/>
        </xsl:call-template><xsl:text>&#10;</xsl:text>
    </xsl:template>

</xsl:stylesheet>
