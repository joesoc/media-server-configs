<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:xs="http://www.w3.org/2001/XMLSchema" version="1.0">
    <xsl:output method="xml" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>

    <xsl:variable name="uuid" select="/output/metadata/segment/uuid"/>

    <xsl:variable name="importantRecordId">
        <xsl:value-of select="/output/metadata/segment/importantRecord//id"/>
    </xsl:variable>

    <xsl:variable name="reference" select="$uuid"/>
    <xsl:variable name="dredbname">
        <xsl:choose>
            <xsl:when test="not(/output/metadata/engineDetails/labels/label[@name='dredbname'])">
                <xsl:text>News</xsl:text>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="/output/metadata/engineDetails/labels/label[@name='dredbname']/@value"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:variable>

    <xsl:variable name="start" select="/output/metadata/segment/startTime"/>
    <xsl:variable name="startISO" select="/output/metadata/segment/startTime/@iso8601"/>
    <xsl:variable name="startSimplified">
        <xsl:value-of select="substring($startISO,1,10)"/>
        <xsl:text> </xsl:text>
        <xsl:value-of select="substring($startISO,12,8)"/>
    </xsl:variable>
    <xsl:variable name="end" select="/output/metadata/segment/startTime/endTime"/>

    <!-- BIfHI won't be happy if this track doesn't exist -->
    <xsl:variable name="streamID" select="/output/results/track[@name='RollingBufferEncode.Proxy']/record/ProxyAndUUIDData/proxy/@url"/>

    <xsl:variable name="source">
        <!-- Backwards compatibility -->
        <xsl:value-of select="/output/metadata/engineDetails/labels/label[@name='source' or @name='channel']/@value"/>
    </xsl:variable>

    <xsl:variable name="sourceType">
        <xsl:choose>
            <!-- Backwards compatibility -->
            <xsl:when test="not(/output/metadata/engineDetails/labels/label[@name='sourceType'])">
                <xsl:text>channel</xsl:text>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="/output/metadata/engineDetails/labels/label[@name='sourceType']/@value"/>
            </xsl:otherwise>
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

    <xsl:variable name="hpeMMAPProxyBase">
        <xsl:choose>
            <xsl:when test="$sourceType='channel'">
                <xsl:text>/media/channels?channel=</xsl:text>
            </xsl:when>
            <xsl:otherwise>
                <xsl:text>/media/cameras?camera=</xsl:text>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:variable>


    <xsl:variable name="source_type_field">
        <xsl:choose>
            <xsl:when test="/output/metadata/engineDetails/labels/label[@name='sourceType']/@value='channel'">
                <xsl:text>Broadcast</xsl:text>
            </xsl:when>
            <xsl:when test="/output/metadata/engineDetails/labels/label[@name='sourceType']/@value='camera'">
                <xsl:text>CCTV</xsl:text>
            </xsl:when>
            <!-- Backwards compatibility -->
            <xsl:otherwise>
                <xsl:text>Broadcast</xsl:text>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:variable>

    <xsl:variable name="source_field">
        <xsl:choose>
            <xsl:when test="/output/metadata/engineDetails/labels/label[@name='sourceType']/@value='channel'">
                <xsl:value-of select="$source"/><xsl:text> Broadcast Channel</xsl:text>
            </xsl:when>
            <xsl:when test="/output/metadata/engineDetails/labels/label[@name='sourceType']/@value='camera'">
                <xsl:value-of select="$source"/><xsl:text> CCTV Camera</xsl:text>
            </xsl:when>
            <!-- Backwards compatibility -->
            <xsl:otherwise>
                <xsl:value-of select="$source"/><xsl:text> Broadcast Channel</xsl:text>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:variable>

    <xsl:variable name="mp4UrlBase" select="/output/metadata/engineDetails/labels/label[@name='mp4UrlBase']/@value"/>

    <xsl:variable name="mp4StartTime" select="/output/metadata/segment/importantRecord/timestamp/startTime/@iso8601"/>
    <!-- 2016-02-25T11:34:59.442202Z -->
    <!-- 12345678901234567890      -->
    <xsl:variable name="mp4_Year" select="substring($mp4StartTime,1,4)"/>
    <xsl:variable name="mp4_Month" select="substring($mp4StartTime,6,2)"/>
    <xsl:variable name="mp4_Day" select="substring($mp4StartTime,9,2)"/>
    <xsl:variable name="mp4_Hour" select="substring($mp4StartTime,12,2)"/>
    <xsl:variable name="mp4_Min" select="substring($mp4StartTime,15,2)"/>
    <xsl:variable name="mp4_Sec" select="substring($mp4StartTime,18,2)"/>
    <xsl:variable name="mp4Path">
        <xsl:value-of select="$streamID"/><xsl:text>/</xsl:text>
        <xsl:value-of select="$mp4_Year"/><xsl:text>/</xsl:text>
        <xsl:value-of select="$mp4_Month"/><xsl:text>/</xsl:text>
        <xsl:value-of select="$mp4_Day"/><xsl:text>/</xsl:text>
        <xsl:value-of select="$mp4_Hour"/>
        <xsl:value-of select="$mp4_Min"/>
        <xsl:value-of select="$mp4_Sec"/><xsl:text>_</xsl:text>
        <xsl:value-of select="/output/metadata/segment/sequence"/><xsl:text>.mp4</xsl:text>
    </xsl:variable>
    <xsl:variable name="mp4FullUrl">
        <xsl:value-of select="$mp4UrlBase"/><xsl:text>/</xsl:text>
        <xsl:value-of select="$mp4Path"/>
    </xsl:variable>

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
        <DRETITLE>
            <xsl:choose>
                <xsl:when test="not(results/track/xs:schema/xs:complexType[@name='SpeechToTextResult'])">
                    <xsl:apply-templates select="metadata/segment/importantRecord/*" mode="title"/>
                </xsl:when>
                <xsl:when test="$sourceType = 'channel'">
                    <xsl:value-of select="$source"/>
                    <xsl:text> - </xsl:text>
                    <xsl:value-of select="$startSimplified"/><xsl:text> UTC</xsl:text>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:apply-templates select="results/track/xs:schema/xs:complexType[@name='SpeechToTextResult']/../../record[position() &lt; 15]/*">
                        <xsl:with-param name="delimiter">
                            <xsl:text> </xsl:text>
                        </xsl:with-param>
                    </xsl:apply-templates>
                    <xsl:text>... </xsl:text>
                </xsl:otherwise>
            </xsl:choose>
        </DRETITLE>
        <DREDATE><xsl:value-of select='format-number($start div 1000000, "#")'/></DREDATE>
        <AU_REPOSITORY_METADATA_TYPE_STRING>video</AU_REPOSITORY_METADATA_TYPE_STRING>
        <CONTENT_TYPE>video</CONTENT_TYPE>
        <DREDBNAME><xsl:value-of select="$dredbname"/></DREDBNAME>
        <SOURCE_TYPE><xsl:value-of select="$source_type_field"/></SOURCE_TYPE>
        <OFFSET>0</OFFSET>
        <SOURCE><xsl:value-of select="$source_field"/></SOURCE>
        <AU_REPOSITORY_METADATA_URL_FILE_STRING><xsl:value-of select="$mp4FullUrl"/></AU_REPOSITORY_METADATA_URL_FILE_STRING>
        <URL><xsl:value-of select="$mp4FullUrl"/></URL>
        <PREVIEW_THUMBNAIL_BASE64><xsl:value-of select="$preview_thumbnail_base64"/></PREVIEW_THUMBNAIL_BASE64>
        <MMAP_PROXY_URL><xsl:value-of select="$hpeMMAPProxyBase"/><xsl:value-of select="$source"/>&amp;start=<xsl:value-of select="$startISO"/></MMAP_PROXY_URL>
        <MMAP_EVENT_SOURCE_TYPE><xsl:value-of select="$sourceType"/></MMAP_EVENT_SOURCE_TYPE>
        <MMAP_EVENT_TIME><xsl:value-of select="$startISO"/></MMAP_EVENT_TIME>
        <MMAP_EVENT_SOURCE_NAME><xsl:value-of select="$source"/></MMAP_EVENT_SOURCE_NAME>
        <TRANSCRIPTION_CONTENT>
            <xsl:apply-templates select="results/track/xs:schema/xs:complexType[@name='SpeechToTextResult']/../../record/*">
                <xsl:with-param name="delimiter">
                    <xsl:text> </xsl:text>
                </xsl:with-param>
            </xsl:apply-templates>
        </TRANSCRIPTION_CONTENT>
        <MEDIA_ON_SCREEN_CHARACTER_RECOGNITION_CONTENT>
            <xsl:apply-templates select="results/track/xs:schema/xs:complexType[@name='OCRResultAndImage' or @name='OCRResult']/../../record/*">
                <xsl:with-param name="delimiter">
                    <xsl:text> </xsl:text>
                </xsl:with-param>
            </xsl:apply-templates>
        </MEDIA_ON_SCREEN_CHARACTER_RECOGNITION_CONTENT>
        <xsl:apply-templates select="results/track/xs:schema/xs:complexType[@name='FaceRecognitionResult' or @name='FaceRecognitionResultAndImage']/../../record/*"/>
        <xsl:apply-templates select="results/track/xs:schema/xs:complexType[@name='ObjectRecognitionResult' or @name='ObjectRecognitionResultAndImage']/../../record/*"/>
        <xsl:apply-templates select="results/track/xs:schema/xs:complexType[@name='SpeakerIdResult']/../../record/*"/>

        <xsl:apply-templates select="metadata/segment/importantRecord/*[self::SceneAnalysisResult or self::SceneAnalysisResultAndImage]"/>

        <xsl:apply-templates select="metadata/segment/importantRecord/*[self::NumberPlateResult or self::NumberPlateResultAndImage]"/>
    </xsl:template>

    <xsl:template name="mediaserver_drecontent">
        <xsl:apply-templates select="results/track/xs:schema/xs:complexType[@name='SpeechToTextResult']/../../record/*">
            <xsl:with-param name="delimiter">
                <xsl:text> </xsl:text>
            </xsl:with-param>
        </xsl:apply-templates>
    </xsl:template>

    <xsl:template match="OCRResult|OCRResultAndImage|BarcodeResult|BarcodeResultAndImage|SpeechToTextResult">
        <xsl:param name="delimiter">|</xsl:param>
        <xsl:if test="text != '&lt;s&gt;' and text != '&lt;SIL&gt;' and text != '&lt;Music/Noise&gt;' and text != '&lt;Music&gt;' and text != '&lt;Noise&gt;'">
            <xsl:value-of select="text"/><xsl:value-of select="$delimiter"/>
        </xsl:if>
    </xsl:template>

    <xsl:template match="SpeakerIdResult">
        <xsl:if test="speakerName != 'Unknown_' and speakerName != 'NonSpeech_'">
            <MEDIA_SPEAKER_RECOGNITION_CONTENT>
                <xsl:call-template name="string-after-last">
                    <xsl:with-param name="text" select="speakerName"/>
                    <xsl:with-param name="str">/</xsl:with-param>
                </xsl:call-template>
            </MEDIA_SPEAKER_RECOGNITION_CONTENT>
        </xsl:if>
    </xsl:template>

    <xsl:template match="FaceRecognitionResult|FaceRecognitionResultAndImage">
        <xsl:if test="identity/identifier">
            <MEDIA_FACE_RECOGNITION_CONTENT>
                <xsl:value-of select="identity/identifier"/>
            </MEDIA_FACE_RECOGNITION_CONTENT>
        </xsl:if>
    </xsl:template>
    
    <xsl:template match="ObjectRecognitionResult|ObjectRecognitionResultAndImage">
        <xsl:if test="identity/identifier">
            <MEDIA_LOGO_RECOGNITION_CONTENT>
                <xsl:value-of select="identity/identifier"/>
            </MEDIA_LOGO_RECOGNITION_CONTENT>
        </xsl:if>
    </xsl:template>

    <xsl:template match="SceneAnalysisResult|SceneAnalysisResultAndImage" mode="title">
        <xsl:value-of select="object/alarm/category"/>
    </xsl:template>

    <xsl:template match="SceneAnalysisResult|SceneAnalysisResultAndImage">
        <xsl:if test="object/alarm/category">
            <MEDIA_SCENE_ANALYSIS_CONTENT>
                <xsl:value-of select="object/alarm/category"/>
            </MEDIA_SCENE_ANALYSIS_CONTENT>
            <MEDIA_EVENT_TYPE>Scene Analysis</MEDIA_EVENT_TYPE>
        </xsl:if>
    </xsl:template>

    <xsl:template match="NumberPlateResult|NumberPlateResultAndImage" mode="title">
        <xsl:apply-templates select="numberplate/plateread"/>

        <xsl:apply-templates select="/output/results/track/record/ColorClusterResult[id = $importantRecordId]" mode="titleappend"/>

        <xsl:if test="/output/results/track/record/VehicleModelResult[id = $importantRecordId]/vehiclemake != ''">
            <xsl:text> </xsl:text>
            <xsl:value-of select="/output/results/track/record/VehicleModelResult[id = $importantRecordId]/vehiclemake"/>
        </xsl:if>
    </xsl:template>

    <xsl:template match="NumberPlateResult|NumberPlateResultAndImage">
        <xsl:if test="numberplate/plateread != ''">
            <MEDIA_NUMBER_PLATE_CONTENT>
                <xsl:apply-templates select="numberplate/plateread"/>
            </MEDIA_NUMBER_PLATE_CONTENT>
            <MEDIA_EVENT_TYPE>Number Plate</MEDIA_EVENT_TYPE>

            <xsl:apply-templates select="/output/results/track/record/*[(self::VehicleModelResult or self::ColorClusterResult) and id=$importantRecordId]"/>
        </xsl:if>
    </xsl:template>

    <xsl:template match="VehicleModelResult">
        <xsl:if test="vehiclemake != ''">
            <MEDIA_VEHICLE_MAKE_CONTENT>
                <xsl:value-of select="vehiclemake"/>
            </MEDIA_VEHICLE_MAKE_CONTENT>
        </xsl:if>
    </xsl:template>

    <xsl:template match="ColorClusterResult" mode="titleappend">
        <xsl:if test="cluster/colorname != ''">
            <xsl:variable name="maxProp">
                <xsl:call-template name="findMaxProportion"/>
            </xsl:variable>

            <xsl:text> </xsl:text>
            <xsl:value-of select="cluster[proportion=$maxProp]/colorname"/>
        </xsl:if>
    </xsl:template>

    <xsl:template match="ColorClusterResult">
        <xsl:if test="cluster/colorname != ''">
            <xsl:variable name="maxProp">
                <xsl:call-template name="findMaxProportion"/>
            </xsl:variable>

            <MEDIA_VEHICLE_COLOR_CONTENT>
                <xsl:value-of select="cluster[proportion=$maxProp]/colorname"/>
            </MEDIA_VEHICLE_COLOR_CONTENT>
        </xsl:if>
    </xsl:template>

    <xsl:template name="findMaxProportion">
        <xsl:for-each select="cluster/proportion">
            <xsl:sort data-type="number" order="descending"/>
            <xsl:if test="position()=1"><xsl:value-of select="."/></xsl:if>
        </xsl:for-each>
    </xsl:template>

    <xsl:template match="ProxyAndUUIDData">
        <xsl:param name="delimiter">|</xsl:param>
        <xsl:value-of select="proxy/@url"/>
        <xsl:value-of select="$delimiter"/>
    </xsl:template>

    <xsl:template match="proxy">
        <xsl:param name="delimiter">|</xsl:param>
        <xsl:value-of select="@url"/>
        <xsl:value-of select="$delimiter"/>
    </xsl:template>

    <xsl:template match="plateread">
        <xsl:apply-templates select="../subread"/>
        <xsl:value-of select="."/>
    </xsl:template>

    <xsl:template match="subread" name="tokenize">
        <xsl:param name="text" select="."/>
        <xsl:param name="separator" select="'-'"/>
        <xsl:choose>
            <xsl:when test="not(contains($text, $separator))">
                <xsl:call-template name="prependsubread">
                    <xsl:with-param name="text" select="$text"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="prependsubread">
                    <xsl:with-param name="text" select="substring-before($text, $separator)"/>
                </xsl:call-template>

                <xsl:call-template name="tokenize">
                    <xsl:with-param name="text" select="substring-after($text, $separator)"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="prependsubread">
        <xsl:param name="text"/>
        <xsl:if test="$text != ''">
            <xsl:value-of select="$text"/><xsl:text> </xsl:text>
        </xsl:if>
    </xsl:template>

    <!--DO NOTHING-->
    <xsl:template match="*[substring(@name, string-length(@name) -4) = 'Event']"/>
    <xsl:template match="timestamp"/>
    <xsl:template match="trackname"/>
    <xsl:template match="*" mode="title"/>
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
