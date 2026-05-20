<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:xs="http://www.w3.org/2001/XMLSchema" version="1.0">
    <xsl:output method="text" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>

    <xsl:variable name="uuid" select="/output/metadata/segment/uuid"/>
    <xsl:variable name="reference" select="$uuid"/>

    <xsl:variable name="source">
        <xsl:choose>
            <xsl:when test="/output/metadata/engineDetails/labels/label[@name='source']">
                <xsl:value-of select="/output/metadata/engineDetails/labels/label[@name='source']/@value" />
            </xsl:when>
            <xsl:otherwise>Media Source</xsl:otherwise>
        </xsl:choose>
    </xsl:variable>

    <xsl:variable name="content_type">
        <xsl:choose>
            <xsl:when test="/output/metadata/engineDetails/labels/label[@name='content_type']">
                <xsl:value-of select="/output/metadata/engineDetails/labels/label[@name='content_type']/@value" />
            </xsl:when>
            <xsl:otherwise>video</xsl:otherwise>
        </xsl:choose>
    </xsl:variable>

    <xsl:variable name="channel" select="/output/metadata/engineDetails/labels/label[@name='channel']/@value"/>    

    <xsl:variable name="currentTime" select="/output/metadata/segment/currentTime/utcMicroSeconds"/>
    <xsl:variable name="start" select="/output/metadata/segment/startTime"/>
    <xsl:variable name="startISO" select="/output/metadata/segment/startTime/@iso8601"/>
    <xsl:variable name="end" select="/output/metadata/segment/endTime"/>

    <xsl:template match="/output">
        <xsl:text>#DREREFERENCE </xsl:text><xsl:value-of select="$reference"/><xsl:text>&#10;</xsl:text>
        <xsl:text>#DRETITLE </xsl:text><xsl:apply-templates select="results/track/xs:schema/xs:complexType[@name='SpeechToTextResult']/../../record[position() &lt; 15]/*"><xsl:with-param name="delimiter"><xsl:text> </xsl:text></xsl:with-param></xsl:apply-templates><xsl:text>&#10;</xsl:text>
        <xsl:text>#DREDATE </xsl:text><xsl:value-of select='format-number($currentTime div 1000000, "#")'/><xsl:text>&#10;</xsl:text>
        <xsl:text>#DREFIELD STARTTIME="</xsl:text><xsl:value-of select='format-number($start div 1000000, "#")'/><xsl:text>"&#10;</xsl:text>
        <xsl:text>#DREFIELD ENDTIME="</xsl:text><xsl:value-of select='format-number($end div 1000000, "#")'/><xsl:text>"&#10;</xsl:text>
        <!--xsl:text>#DREDBNAME News&#10;</xsl:text-->
        <xsl:text>#DREFIELD CONTENT_TYPE="</xsl:text><xsl:value-of select="$content_type"/><xsl:text>"&#10;</xsl:text>
        <xsl:text>#DREFIELD SOURCE_TYPE="media"&#10;</xsl:text>
        <xsl:text>#DREFIELD OFFSET="0"&#10;</xsl:text>
        <xsl:text>#DREFIELD SOURCE="</xsl:text><xsl:value-of select="$source"/><xsl:text>"&#10;</xsl:text>
        <xsl:text>#DREFIELD URL="</xsl:text><xsl:value-of select="results/track/xs:schema/xs:complexType[@name='ProxyAndUUIDData']/../../record/ProxyAndUUIDData/proxy[contains(@mimeType,'video')]/@name" /><xsl:text>"&#10;</xsl:text>
        <xsl:text>#DREFIELD PREVIEW_THUMBNAIL_BASE64="</xsl:text><xsl:value-of select="results/track/xs:schema/xs:complexType[@name='KeyFrameDataAndImage']/../../record/KeyFrameDataAndImage/image/imagedata"/><xsl:text>"&#10;</xsl:text>
        <xsl:apply-templates select="results/track"/>
        <xsl:text>#DRECONTENT&#10; </xsl:text><xsl:call-template name="mediaserver_drecontent"/><xsl:text>&#10;</xsl:text>
        <xsl:text>#DREENDDOC&#10;</xsl:text>
    </xsl:template>

    <xsl:template name="mediaserver_drecontent">
        <xsl:apply-templates select="results/track/xs:schema/xs:complexType[@name='SpeechToTextResult']/../../record/*"><xsl:with-param name="delimiter"><xsl:text> </xsl:text></xsl:with-param></xsl:apply-templates>
    </xsl:template>

    <xsl:template match="track[@type='ProxyData']">
        <xsl:text>#DREFIELD SOURCE_PROXY="</xsl:text>
            <xsl:apply-templates select="record/*"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="proxy">
        <xsl:text>#DREFIELD SOURCE_NAME="</xsl:text>
            <xsl:value-of select="@name"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="track[xs:schema/xs:complexType[substring(@name, string-length(@name) -4) != 'Event' and substring(@name, 1, 6) != 'Speech' and substring(@name, 1, 3) != 'OCR']]">
        <xsl:apply-templates select="record/*"/>
    </xsl:template>

    <xsl:template match="ProxyAndUUIDData">
        <xsl:text>#DREFIELD PROXY="</xsl:text>
            <xsl:apply-templates select="proxy"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="AlertPathResult|AlertPathResultAndImage">
        <xsl:text>#DREFIELD MEDIA_ALERT_PATH_CONTENT="</xsl:text>
            <xsl:value-of select="text"/>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="AlertRegionResult|AlertRegionResultAndImage">
        <xsl:text>#DREFIELD MEDIA_ALERT_REGION_CONTENT="</xsl:text>
            <xsl:value-of select="text"/>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="AlertStationaryResult|AlertStationaryResultAndImage">
        <xsl:text>#DREFIELD MEDIA_ALERT_STATIONARY_CONTENT="</xsl:text>
            <xsl:value-of select="text"/>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="TripWiresResult|TripWiresResultAndImage">
        <xsl:text>#DREFIELD MEDIA_ALERT_TRIP_WIRES_CONTENT="</xsl:text>
            <xsl:value-of select="text"/>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="AudioCategorizeResult|AudioCategorizeResultAndAudio">
        <xsl:text>#DREFIELD MEDIA_AUDIO_CATEGORIZE_CONTENT="</xsl:text>
            <xsl:text>Category: </xsl:text><xsl:value-of select="category"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="confidence"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="AudioMatchResult">
        <xsl:text>#DREFIELD MEDIA_AUDIO_MATCH_CONTENT="</xsl:text>
            <xsl:text>Identitfier: </xsl:text><xsl:value-of select="identity/identifier"/>
            <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
            <xsl:text> Score: </xsl:text><xsl:value-of select="identity/confidence"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="BarcodeResult|BarcodeResultAndImage">
        <xsl:text>#DREFIELD MEDIA_BARCODE_CONTENT="</xsl:text>
            <xsl:value-of select="text"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="ClothingResult|ClothingResultAndImage">
        <xsl:text>#DREFIELD MEDIA_CLOTHING_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> parentId: </xsl:text><xsl:value-of select="parentID"/>
            <xsl:text> Type: </xsl:text><xsl:value-of select="regiontype"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="ColorClusterResult">
        <xsl:text>#DREFIELD MEDIA_COLOR_CLUSTER_CONTENT="</xsl:text>
            <xsl:text>Colorspace: </xsl:text><xsl:value-of select="colorspace"/>
            <xsl:for-each select="cluster">
            <xsl:text> - {</xsl:text><xsl:value-of select="color"/>
            <xsl:text>, </xsl:text><xsl:value-of select="proportion"/><xsl:text>}</xsl:text>
            </xsl:for-each>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="ColorClusterImage">
        <xsl:text>#DREFIELD MEDIA_COLOR_CLUSTER_IMAGE_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="DemographicsResult|DemographicsResultAndImage">
        <xsl:text>#DREFIELD MEDIA_DEMOGRAPHICS_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Age: </xsl:text><xsl:value-of select="age"/>
            <xsl:text> Gender: </xsl:text><xsl:value-of select="gender"/>
            <xsl:text> Ethnicity: </xsl:text><xsl:value-of select="ethnicity"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="EnrollResult|EnrollResultAndImage">
        <xsl:text>#DREFIELD MEDIA_ENROLL_CONTENT="</xsl:text>
            <xsl:text>Identitfier: </xsl:text><xsl:value-of select="identity/identifier"/>
            <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
            <xsl:text> Error: </xsl:text><xsl:value-of select="error"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="FaceResult|FaceResultAndImage">
        <xsl:text>#DREFIELD MEDIA_FACE_DETECTION_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="face/region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="face/region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="face/region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="face/region/height"/>
            <xsl:text>)</xsl:text>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="FaceRecognitionResult|FaceRecognitionResultAndImage">
        <xsl:text>#DREFIELD MEDIA_FACE_RECOGNITION_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Identitfier: </xsl:text><xsl:value-of select="identity/identifier"/>
            <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="identity/confidence"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="FaceStateResult|FaceStateResultAndImage">
        <xsl:text>#DREFIELD MEDIA_FACE_STATE_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Expression: </xsl:text><xsl:value-of select="expression"/>
            <xsl:text> EyesOpen: </xsl:text><xsl:value-of select="eyesopen"/>
            <xsl:text> Spectacles: </xsl:text><xsl:value-of select="spectacles"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="ImageClassificationResult|ImageClassificationResultAndImage">
        <xsl:text>#DREFIELD MEDIA_IMAGE_CLASSIFICATION_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Identitfier: </xsl:text><xsl:value-of select="classification/identifier"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="classification/confidence"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="ImageComparisonResult|ImageComparisonResultAndImage">
        <xsl:text>#DREFIELD MEDIA_IMAGE_COMPARISON_CONTENT="</xsl:text>
            <xsl:text>Identitfier: </xsl:text><xsl:value-of select="identity/identifier"/>
            <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
            <xsl:for-each select="changedRegion">
                <xsl:text> changedRegion[</xsl:text><xsl:value-of select="position()"/><xsl:text>]: (</xsl:text>
                <xsl:apply-templates select="."/>
                <xsl:text>)</xsl:text>
                <xsl:if test="position() &lt; last()">
                    <xsl:text>,</xsl:text>
                </xsl:if>
            </xsl:for-each>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="changedRegion">
        <xsl:text>Region: (</xsl:text><xsl:value-of select="region/left"/>
        <xsl:text>,</xsl:text>
        <xsl:value-of select="region/top"/>
        <xsl:text>,</xsl:text>
        <xsl:value-of select="region/width"/>
        <xsl:text>,</xsl:text>
        <xsl:value-of select="region/height"/>
        <xsl:text>) Score: </xsl:text>
        <xsl:value-of select="score"/>
    </xsl:template>

    <xsl:template match="ImageDescriptionResult|ImageDescriptionResultAndImage">
        <xsl:text>#DREFIELD MEDIA_IMAGE_DESCRITPTION_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Description: </xsl:text><xsl:value-of select="text"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="ImageHashResult">
        <xsl:text>#DREFIELD MEDIA_IMAGE_HASH_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Identitfier: </xsl:text><xsl:value-of select="identity/identifier"/>
            <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="identity/confidence"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="KeyFrameData|KeyFrameDataAndImage">
        <xsl:text>#DREFIELD MEDIA_KEYFRAME_CONTENT="</xsl:text>
            <xsl:value-of select="id"/>
            <xsl:text> time: </xsl:text><xsl:value-of select="../timestamp/startTime/@iso8601"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="LanguageIdResult|LanguageIdResultAndAudio">
        <xsl:text>#DREFIELD MEDIA_LANGUAGE_RECOGNITION_CONTENT="</xsl:text>
            <xsl:text>Language: </xsl:text><xsl:value-of select="language"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="NewsSegmentationResult">
        <xsl:text>#DREFIELD MEDIA_NEWS_TERMS_CONTENT="</xsl:text>
            <xsl:apply-templates select="terms/term"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="term">
        <xsl:param name="delimiter">|</xsl:param>
        <xsl:value-of select="text"/><xsl:value-of select="$delimiter"/>
    </xsl:template>

    <xsl:template match="NumberPlateResult|NumberPlateResultAndImage">
        <xsl:text>#DREFIELD MEDIA_NUMBERPLATE_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:apply-templates select="numberplate"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="numberplate">
        <xsl:text> Plate: </xsl:text><xsl:value-of select="plateread"/>
        <xsl:text> Subread: </xsl:text><xsl:value-of select="subread"/>
        <xsl:text> Type: </xsl:text><xsl:value-of select="platetype"/>
        <xsl:text> Score: </xsl:text><xsl:value-of select="score"/>
        <xsl:text> Vehicle type: </xsl:text><xsl:value-of select="vehicletype"/>
        <xsl:text> State: </xsl:text><xsl:value-of select="state"/>
        <xsl:text> Country: </xsl:text><xsl:value-of select="country"/>
    </xsl:template>

    <xsl:template match="ObjectClassRecognitionResult|ObjectClassRecognitionResultAndImage">
        <xsl:text>#DREFIELD MEDIA_OBJECTCLASS_RECOGNITION_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Identitfier: </xsl:text><xsl:value-of select="classification/identifier"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="classification/confidence"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="ObjectRecognitionResult|ObjectRecognitionResultAndImage">
        <xsl:text>#DREFIELD MEDIA_LOGO_RECOGNITION_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Identitfier: </xsl:text><xsl:value-of select="identity/identifier"/>
            <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="identity/confidence"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="track[xs:schema/xs:complexType[substring(@name, 1, 3) = 'OCR']]">
        <xsl:text>#DREFIELD MEDIA_ON_SCREEN_CHARACTER_RECOGNITION_CONTENT="</xsl:text>
            <xsl:apply-templates select="record/*"><xsl:with-param name="delimiter"><xsl:text> </xsl:text></xsl:with-param></xsl:apply-templates>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="track[xs:schema/xs:complexType[substring(@name, 1, 6) = 'Speech']]">
        <xsl:text>#DREFIELD TRANSCRIPTION_CONTENT="</xsl:text>
            <xsl:apply-templates select="record/*"><xsl:with-param name="delimiter"><xsl:text> </xsl:text></xsl:with-param></xsl:apply-templates>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="OCRResult|OCRResultAndImage|SpeechToTextResult">
        <xsl:param name="delimiter">|</xsl:param>
        <xsl:if test="text != '&lt;s&gt;' and text != '&lt;SIL&gt;' and text != '&lt;Music/Noise&gt;' ">
            <xsl:value-of select="text"/><xsl:value-of select="$delimiter"/>
        </xsl:if>
    </xsl:template>

    <xsl:template match="PersistentChangeDetectionResult|PersistentChangeDetectionResultAndImage">
        <xsl:text>#DREFIELD MEDIA_PERSISTENT_CHANGE_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="PunctuateSpeechData">
        <xsl:text>#DREFIELD MEDIA_PUNCTUATE_SPEECH_CONTENT="</xsl:text>
            <xsl:value-of select="text"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="SceneAnalysisResult|SceneAnalysisResultAndImage">
        <xsl:text>#DREFIELD MEDIA_SCENE_ANALYSIS_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Category: </xsl:text><xsl:value-of select="object/alarm/category"/>
            <xsl:text> Score: </xsl:text><xsl:value-of select="object/alarm/score"/>
            <xsl:text> Center: (</xsl:text><xsl:value-of select="object/center/x"/><xsl:text>,</xsl:text><xsl:value-of select="object/center/y"/><xsl:text>)</xsl:text>
            <xsl:text> Velocity: (</xsl:text><xsl:value-of select="object/velocity/x"/><xsl:text>,</xsl:text><xsl:value-of select="object/velocity/y"/><xsl:text>)</xsl:text>
            <xsl:text> Duration: </xsl:text><xsl:value-of select="object/duration"/>
            <xsl:text> Timeinroi: </xsl:text><xsl:value-of select="object/timeinroi"/>
            <xsl:text> Size: </xsl:text><xsl:value-of select="object/size"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="SpeakerIdResult">
        <xsl:if test="speakerName != 'Unknown_'">
            <xsl:text>#DREFIELD MEDIA_SPEAKER_RECOGNITION_CONTENT="</xsl:text>
                <xsl:call-template name="string-after-last">
                    <xsl:with-param name="text" select="speakerName"/>
                    <xsl:with-param name="str">/</xsl:with-param>
                </xsl:call-template>
                <xsl:text> Gender: </xsl:text><xsl:value-of select="gender"/>
                <xsl:text> Confidence: </xsl:text><xsl:value-of select="identity/confidence"/>
            <xsl:text>"&#10;</xsl:text>
        </xsl:if>
    </xsl:template>

    <xsl:template match="TextDetectionResult|TextDetectionResultAndImage">
        <xsl:text>#DREFIELD MEDIA_TEXT_DETECTION_CONTENT="</xsl:text>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="confidence"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="TextSegmentationData">
        <xsl:text>#DREFIELD MEDIA_TEXT_SEGMENTATION_CONTENT="</xsl:text>
            <xsl:value-of select="text"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="TrafficLightResult">
        <xsl:text>#DREFIELD MEDIA_TRAFFIC_LIGHT_CONTENT="</xsl:text>
            <xsl:value-of select="red"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="VehicleModelResult|VehicleModelResultAndImage">
        <xsl:if test="identity/identifier">
            <xsl:text>#DREFIELD MEDIA_VEHICLE_MODEL_CONTENT="</xsl:text>
                <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
                <xsl:text> Identifier: </xsl:text><xsl:value-of select="identity/identifier"/>
                <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
                <xsl:text> Confidence: </xsl:text><xsl:value-of select="identity/confidence"/>
            <xsl:text>"&#10;</xsl:text>
        </xsl:if>
    </xsl:template>

    <xsl:template match="VideoSegmentationResult|VideoSegmentationResultAndImage">
        <xsl:text>#DREFIELD MEDIA_VIDEO_SEGMENTATION_CONTENT="</xsl:text>
            <xsl:value-of select="transition"/>
        <xsl:text>"&#10;</xsl:text>
    </xsl:template>

    <!--DO NOTHING-->
    <xsl:template match="OverlayOutput"/>
    <xsl:template match="DrawOutput"/>
    <xsl:template match="track[xs:schema/xs:complexType[substring(@name, string-length(@name) -4) = 'Event']]"/>
    <xsl:template match="timestamp"/>
    <xsl:template match="pageNumber"/>
    <xsl:template match="startTime"/>
    <xsl:template match="trackname"/>
    <xsl:template match="originaltrackname"/>

    <xsl:template name="string-after-last">
        <xsl:param name="text"/>
        <xsl:param name="str"/>
        <xsl:choose>
            <xsl:when test="$text = '' or $str = ''or not($str)">
                <!-- Prevent hanging -->
                <xsl:value-of select="$text"/>
            </xsl:when>
            <xsl:when test="contains($text, $str)">
                <xsl:call-template name="string-after-last">
                    <xsl:with-param name="text" select="substring-after($text,$str)"/>
                    <xsl:with-param name="str" select="$str"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$text"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

</xsl:stylesheet>
