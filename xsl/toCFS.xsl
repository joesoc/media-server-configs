<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:xs="http://www.w3.org/2001/XMLSchema" version="1.0">
    <xsl:output method="xml" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>

    <xsl:variable name="uuid" select="/output/metadata/segment/uuid"/>
    <xsl:variable name="reference" select="$uuid"/>
    <xsl:variable name="dredbname" select="/output/metadata/engineDetails/config/idolDB"/>
    
    <xsl:variable name="source">
        <xsl:choose>
            <xsl:when test="/output/metadata/engineDetails/labels/label[@name='source']">
                <xsl:value-of select="/output/metadata/engineDetails/labels/label[@name='source']/@value" />
            </xsl:when>
            <xsl:otherwise>Media Source</xsl:otherwise>
        </xsl:choose>
    </xsl:variable>

    <xsl:variable name="preview_thumbnail_base64">
        <xsl:choose>
            <xsl:when test="/output/results/track[@name='ScaleKeyframes.Output']/record/KeyFrameDataAndImage/image/imagedata">
                <xsl:value-of select="/output/results/track[@name='ScaleKeyframes.Output']/record/KeyFrameDataAndImage/image/imagedata"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="/output/results/track/record/*/image/imagedata"/>
            </xsl:otherwise>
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
        <adds>
            <add>
                <document>
                    <reference><xsl:value-of select="$reference"/></reference>
                    <xmlmetadata>
                        <xsl:call-template name="mediaserver_data"/>
                    </xmlmetadata>
                    <pages>
                        <xsl:attribute name="content">
                            <xsl:call-template name="mediaserver_drecontent"/>
                        </xsl:attribute>
                    </pages>
                </document>
            </add>
        </adds>
    </xsl:template>

    <xsl:template name="mediaserver_data">
        <DRETITLE><xsl:apply-templates select="results/track/xs:schema/xs:complexType[@name='SpeechToTextResult']/../../record[position() &lt; 15]/*"><xsl:with-param name="delimiter"><xsl:text> </xsl:text></xsl:with-param></xsl:apply-templates></DRETITLE>
        <DREDATE><xsl:value-of select='format-number($currentTime div 1000000, "#")'/></DREDATE>
        <STARTTIME><xsl:value-of select='format-number($start div 1000000, "#")'/></STARTTIME>
        <ENDTIME><xsl:value-of select='format-number($end div 1000000, "#")'/></ENDTIME>
        <DREDBNAME><xsl:value-of select="$dredbname"/></DREDBNAME>
        <AU_REPOSITORY_METADATA_TYPE_STRING><xsl:value-of select="$content_type"/></AU_REPOSITORY_METADATA_TYPE_STRING>
        <CONTENT_TYPE><xsl:value-of select="$content_type"/></CONTENT_TYPE>
        <SOURCE_TYPE>media</SOURCE_TYPE>
        <OFFSET>0</OFFSET>
        <SOURCE><xsl:value-of select="$source"/></SOURCE>
        <AU_REPOSITORY_METADATA_URL_FILE_STRING><xsl:value-of select="results/track/xs:schema/xs:complexType[@name='ProxyAndUUIDData']/../../record/ProxyAndUUIDData/proxy[contains(@mimeType,'video')]/@name" /></AU_REPOSITORY_METADATA_URL_FILE_STRING>
        <URL><xsl:value-of select="results/track/xs:schema/xs:complexType[@name='ProxyAndUUIDData']/../../record/ProxyAndUUIDData/proxy[contains(@mimeType,'video')]/@name" /></URL>
        <PREVIEW_THUMBNAIL_BASE64><xsl:value-of select="$preview_thumbnail_base64"/></PREVIEW_THUMBNAIL_BASE64>
        <xsl:apply-templates select="results/track"/>
    </xsl:template>
    
    <xsl:template name="mediaserver_drecontent">
        <xsl:apply-templates select="results/track/xs:schema/xs:complexType[@name='SpeechToTextResult']/../../record/*"><xsl:with-param name="delimiter"><xsl:text> </xsl:text></xsl:with-param></xsl:apply-templates>
    </xsl:template>
    
    <xsl:template match="track[@type='ProxyData']">
        <SOURCE_PROXY>
            <xsl:apply-templates select="record/*"/>
        </SOURCE_PROXY>
    </xsl:template>

    <xsl:template match="ProxyData">
        <SOURCE_NAME>
            <xsl:value-of select="@name"/>
        </SOURCE_NAME>
    </xsl:template>

    <xsl:template match="ProxyAndUUIDData">
        <PROXY>
            <xsl:apply-templates select="proxy"/>
        </PROXY>
    </xsl:template>

    <xsl:template match="proxy">
        <SOURCE_NAME>
            <xsl:value-of select="@name"/>
        </SOURCE_NAME>
    </xsl:template>

    <xsl:template match="track[xs:schema/xs:complexType[substring(@name, string-length(@name) -4) != 'Event' and substring(@name, 1, 6) != 'Speech' and substring(@name, 1, 3) != 'OCR']]">
        <xsl:apply-templates select="record/*"/>
    </xsl:template>

    <xsl:template match="AlertPathResult|AlertPathResultAndImage">
        <MEDIA_ALERT_PATH_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
        </MEDIA_ALERT_PATH_CONTENT>
    </xsl:template>

    <xsl:template match="AlertRegionResult|AlertRegionResultAndImage">
        <MEDIA_ALERT_REGION_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
        </MEDIA_ALERT_REGION_CONTENT>
    </xsl:template>

    <xsl:template match="AlertStationaryResult|AlertStationaryResultAndImage">
        <MEDIA_ALERT_STATIONARY_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
        </MEDIA_ALERT_STATIONARY_CONTENT>
    </xsl:template>

    <xsl:template match="TripWiresResult|TripWiresResultAndImage">
        <MEDIA_ALERT_TRIP_WIRES_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
        </MEDIA_ALERT_TRIP_WIRES_CONTENT>
    </xsl:template>

    <xsl:template match="AudioCategorizeResult|AudioCategorizeResultAndAudio">
        <MEDIA_AUDIO_CATEGORIZE_CONTENT>
            <xsl:text>Category: </xsl:text><xsl:value-of select="category"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="confidence"/>
        </MEDIA_AUDIO_CATEGORIZE_CONTENT>
    </xsl:template>

    <xsl:template match="AudioMatchResult">
        <MEDIA_AUDIO_MATCH_CONTENT>
            <xsl:text>Identitfier: </xsl:text><xsl:value-of select="identity/identifier"/>
            <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
            <xsl:text> Score: </xsl:text><xsl:value-of select="identity/confidence"/>
        </MEDIA_AUDIO_MATCH_CONTENT>
    </xsl:template>

    <xsl:template match="BarcodeResult|BarcodeResultAndImage">
        <MEDIA_BARCODE_CONTENT>
            <xsl:value-of select="text"/>
        </MEDIA_BARCODE_CONTENT>
    </xsl:template>

    <xsl:template match="ClothingResult|ClothingResultAndImage">
        <MEDIA_CLOTHING_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> parentId: </xsl:text><xsl:value-of select="parentID"/>
            <xsl:text> Type: </xsl:text><xsl:value-of select="regiontype"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
        </MEDIA_CLOTHING_CONTENT>
    </xsl:template>

    <xsl:template match="ColorClusterResult">
        <MEDIA_COLOR_CLUSTER_CONTENT>
            <xsl:text>Colorspace: </xsl:text><xsl:value-of select="colorspace"/>
            <xsl:for-each select="cluster">
            <xsl:text> - {</xsl:text><xsl:value-of select="color"/>
            <xsl:text>, </xsl:text><xsl:value-of select="proportion"/><xsl:text>}</xsl:text>
            </xsl:for-each>
        </MEDIA_COLOR_CLUSTER_CONTENT>
    </xsl:template>

    <xsl:template match="ColorClusterImage">
       <MEDIA_COLOR_CLUSTER_IMAGE_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
        </MEDIA_COLOR_CLUSTER_IMAGE_CONTENT>
    </xsl:template>

    <xsl:template match="DemographicsResult|DemographicsResultAndImage">
        <MEDIA_DEMOGRAPHICS_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Age: </xsl:text><xsl:value-of select="age"/>
            <xsl:text> Gender: </xsl:text><xsl:value-of select="gender"/>
            <xsl:text> Ethnicity: </xsl:text><xsl:value-of select="ethnicity"/>
        </MEDIA_DEMOGRAPHICS_CONTENT>
    </xsl:template>

    <xsl:template match="EnrollResult|EnrollResultAndImage">
        <MEDIA_ENROLL_CONTENT>
            <xsl:text>Identitfier: </xsl:text><xsl:value-of select="identity/identifier"/>
            <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
            <xsl:text> Error: </xsl:text><xsl:value-of select="error"/>
        </MEDIA_ENROLL_CONTENT>
    </xsl:template>

    <xsl:template match="FaceResult|FaceResultAndImage">
        <MEDIA_FACE_DETECTION_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="face/region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="face/region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="face/region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="face/region/height"/>
            <xsl:text>)</xsl:text>
        </MEDIA_FACE_DETECTION_CONTENT>
    </xsl:template>

    <xsl:template match="FaceRecognitionResult|FaceRecognitionResultAndImage">
        <MEDIA_FACE_RECOGNITION_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Identitfier: </xsl:text><xsl:value-of select="identity/identifier"/>
            <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="identity/confidence"/>
        </MEDIA_FACE_RECOGNITION_CONTENT>
    </xsl:template>

    <xsl:template match="FaceStateResult|FaceStateResultAndImage">
        <MEDIA_FACE_STATE_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Expression: </xsl:text><xsl:value-of select="expression"/>
            <xsl:text> EyesOpen: </xsl:text><xsl:value-of select="eyesopen"/>
            <xsl:text> Spectacles: </xsl:text><xsl:value-of select="spectacles"/>
        </MEDIA_FACE_STATE_CONTENT>
    </xsl:template>

    <xsl:template match="ImageClassificationResult|ImageClassificationResultAndImage">
        <MEDIA_IMAGE_CLASSIFICATION_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Identitfier: </xsl:text><xsl:value-of select="classification/identifier"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="classification/confidence"/>
        </MEDIA_IMAGE_CLASSIFICATION_CONTENT>
    </xsl:template>

    <xsl:template match="ImageComparisonResult|ImageComparisonResultAndImage">
        <MEDIA_IMAGE_COMPARISON_CONTENT>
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
        </MEDIA_IMAGE_COMPARISON_CONTENT>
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
        <MEDIA_IMAGE_DESCRITPTION_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Description: </xsl:text><xsl:value-of select="text"/>
        </MEDIA_IMAGE_DESCRITPTION_CONTENT>
    </xsl:template>

    <xsl:template match="ImageHashResult">
        <MEDIA_IMAGE_HASH_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Identitfier: </xsl:text><xsl:value-of select="identity/identifier"/>
            <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="identity/confidence"/>
        </MEDIA_IMAGE_HASH_CONTENT>
    </xsl:template>

    <xsl:template match="KeyFrameData|KeyFrameDataAndImage">
        <MEDIA_KEYFRAME_CONTENT>
            <xsl:value-of select="id"/>
            <xsl:text> time: </xsl:text><xsl:value-of select="../timestamp/startTime/@iso8601"/>
        </MEDIA_KEYFRAME_CONTENT>
    </xsl:template>

    <xsl:template match="LanguageIdResult|LanguageIdResultAndAudio">
        <MEDIA_LANGUAGE_RECOGNITION_CONTENT>
            <xsl:text>Language: </xsl:text><xsl:value-of select="language"/>
        </MEDIA_LANGUAGE_RECOGNITION_CONTENT>
    </xsl:template>

    <xsl:template match="NewsSegmentationResult">
        <MEDIA_NEWS_TERMS_CONTENT>
            <xsl:apply-templates select="terms/term"/>
        </MEDIA_NEWS_TERMS_CONTENT>
    </xsl:template>

    <xsl:template match="term">
        <xsl:param name="delimiter">|</xsl:param>
        <xsl:value-of select="text"/><xsl:value-of select="$delimiter"/>
    </xsl:template>

    <xsl:template match="NumberPlateResult|NumberPlateResultAndImage">
        <MEDIA_NUMBERPLATE_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:apply-templates select="numberplate"/>
        </MEDIA_NUMBERPLATE_CONTENT>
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
        <MEDIA_OBJECTCLASS_RECOGNITION_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Identitfier: </xsl:text><xsl:value-of select="classification/identifier"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="classification/confidence"/>
        </MEDIA_OBJECTCLASS_RECOGNITION_CONTENT>
    </xsl:template>

    <xsl:template match="ObjectRecognitionResult|ObjectRecognitionResultAndImage">
        <MEDIA_LOGO_RECOGNITION_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Identitfier: </xsl:text><xsl:value-of select="identity/identifier"/>
            <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="identity/confidence"/>
        </MEDIA_LOGO_RECOGNITION_CONTENT>
    </xsl:template>

    <xsl:template match="track[xs:schema/xs:complexType[substring(@name, 1, 3) = 'OCR']]">
        <MEDIA_ON_SCREEN_CHARACTER_RECOGNITION_CONTENT>
            <xsl:apply-templates select="record/*"><xsl:with-param name="delimiter"><xsl:text> </xsl:text></xsl:with-param></xsl:apply-templates>
        </MEDIA_ON_SCREEN_CHARACTER_RECOGNITION_CONTENT>
    </xsl:template>

    <xsl:template match="track[xs:schema/xs:complexType[substring(@name, 1, 6) = 'Speech']]">
        <TRANSCRIPTION_CONTENT>
            <xsl:apply-templates select="record/*"><xsl:with-param name="delimiter"><xsl:text> </xsl:text></xsl:with-param></xsl:apply-templates>
        </TRANSCRIPTION_CONTENT>
    </xsl:template>

    <xsl:template match="OCRResult|OCRResultAndImage|SpeechToTextResult">
        <xsl:param name="delimiter">|</xsl:param>
        <xsl:if test="text != '&lt;s&gt;' and text != '&lt;SIL&gt;' and text != '&lt;Music/Noise&gt;' ">
            <xsl:value-of select="text"/><xsl:value-of select="$delimiter"/>
        </xsl:if>
    </xsl:template>

    <xsl:template match="PersistentChangeDetectionResult|PersistentChangeDetectionResultAndImage">
        <MEDIA_PERSISTENT_CHANGE_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
        </MEDIA_PERSISTENT_CHANGE_CONTENT>
    </xsl:template>

    <xsl:template match="PunctuateSpeechData">
        <MEDIA_PUNCTUATE_SPEECH_CONTENT>
            <xsl:value-of select="text"/>
        </MEDIA_PUNCTUATE_SPEECH_CONTENT>
    </xsl:template>

    <xsl:template match="SceneAnalysisResult|SceneAnalysisResultAndImage">
        <MEDIA_SCENE_ANALYSIS_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Category: </xsl:text><xsl:value-of select="object/alarm/category"/>
            <xsl:text> Score: </xsl:text><xsl:value-of select="object/alarm/score"/>
            <xsl:text> Center: (</xsl:text><xsl:value-of select="object/center/x"/><xsl:text>,</xsl:text><xsl:value-of select="object/center/y"/><xsl:text>)</xsl:text>
            <xsl:text> Velocity: (</xsl:text><xsl:value-of select="object/velocity/x"/><xsl:text>,</xsl:text><xsl:value-of select="object/velocity/y"/><xsl:text>)</xsl:text>
            <xsl:text> Duration: </xsl:text><xsl:value-of select="object/duration"/>
            <xsl:text> Timeinroi: </xsl:text><xsl:value-of select="object/timeinroi"/>
            <xsl:text> Size: </xsl:text><xsl:value-of select="object/size"/>
        </MEDIA_SCENE_ANALYSIS_CONTENT>
    </xsl:template>

    <xsl:template match="SpeakerIdResult">
        <xsl:if test="speakerName != 'Unknown_'">
            <MEDIA_SPEAKER_RECOGNITION_CONTENT>
                <xsl:call-template name="string-after-last">
                    <xsl:with-param name="text" select="speakerName"/>
                    <xsl:with-param name="str">/</xsl:with-param>
                </xsl:call-template>
                <xsl:text> Gender: </xsl:text><xsl:value-of select="gender"/>
                <xsl:text> Confidence: </xsl:text><xsl:value-of select="identity/confidence"/>
            </MEDIA_SPEAKER_RECOGNITION_CONTENT>
        </xsl:if>
    </xsl:template>

    <xsl:template match="TextDetectionResult|TextDetectionResultAndImage">
        <MEDIA_TEXT_DETECTION_CONTENT>
            <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
            <xsl:text> Region: (</xsl:text><xsl:value-of select="region/left"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/top"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/width"/>
            <xsl:text>, </xsl:text><xsl:value-of select="region/height"/>
            <xsl:text>)</xsl:text>
            <xsl:text> Confidence: </xsl:text><xsl:value-of select="confidence"/>
        </MEDIA_TEXT_DETECTION_CONTENT>
    </xsl:template>

    <xsl:template match="TextSegmentationData">
        <MEDIA_TEXT_SEGMENTATION_CONTENT>
            <xsl:value-of select="text"/>
        </MEDIA_TEXT_SEGMENTATION_CONTENT>
    </xsl:template>

    <xsl:template match="TrafficLightResult">
        <MEDIA_TRAFFIC_LIGHT_CONTENT>
            <xsl:value-of select="red"/>
        </MEDIA_TRAFFIC_LIGHT_CONTENT>
    </xsl:template>

    <xsl:template match="VehicleModelResult|VehicleModelResultAndImage">
        <xsl:if test="identity/identifier">
            <MEDIA_VEHICLE_MODEL_CONTENT>
                <xsl:text>Id: </xsl:text><xsl:value-of select="id"/>
                <xsl:text> Identifier: </xsl:text><xsl:value-of select="identity/identifier"/>
                <xsl:text> Database: </xsl:text><xsl:value-of select="identity/database"/>
                <xsl:text> Confidence: </xsl:text><xsl:value-of select="identity/confidence"/>
            </MEDIA_VEHICLE_MODEL_CONTENT>
        </xsl:if>
    </xsl:template>

    <xsl:template match="VideoSegmentationResult|VideoSegmentationResultAndImage">
        <MEDIA_VIDEO_SEGMENTATION_CONTENT>
            <xsl:value-of select="transition"/>
        </MEDIA_VIDEO_SEGMENTATION_CONTENT>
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
