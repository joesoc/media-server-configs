<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0" xmlns:xs="http://www.w3.org/2001/XMLSchema">
    <xsl:output method="text" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>
    <xsl:strip-space elements="*" />

    <xsl:variable name="startTime"><xsl:value-of select="/output/metadata/session/startTime/@iso8601"/></xsl:variable>

	<xsl:variable name="eventTrack"><xsl:value-of select="/output/metadata/engineDetails/config/eventTrack"/></xsl:variable>

    <xsl:variable name="export"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'export']/@value"/></xsl:variable>
    <xsl:variable name="exportDatabase"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'exportDatabase']/@value"/></xsl:variable>
    <xsl:variable name="exportHostname"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'exportHostname']/@value"/></xsl:variable>
    <xsl:variable name="exportPort"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'exportPort']/@value"/></xsl:variable>

    <xsl:variable name="ocrTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'ocrTrack']/@value"/></xsl:variable>
    <xsl:variable name="ocrImageTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'ocrImageTrack']/@value"/></xsl:variable>
    <xsl:variable name="ocrThumbnailTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'ocrThumbnailTrack']/@value"/></xsl:variable>

    <xsl:variable name="faceTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'faceTrack']/@value"/></xsl:variable>
    <xsl:variable name="faceImageTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'faceImageTrack']/@value"/></xsl:variable>
    <xsl:variable name="faceThumbnailTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'faceThumbnailTrack']/@value"/></xsl:variable>

    <xsl:variable name="logoTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'logoTrack']/@value"/></xsl:variable>
    <xsl:variable name="logoImageTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'logoImageTrack']/@value"/></xsl:variable>
    <xsl:variable name="logoThumbnailTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'logoThumbnailTrack']/@value"/></xsl:variable>

    <xsl:variable name="storyTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'storyTrack']/@value"/></xsl:variable>
    <xsl:variable name="storyImageTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'storyImageTrack']/@value"/></xsl:variable>
    <xsl:variable name="storyThumbnailTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'storyThumbnailTrack']/@value"/></xsl:variable>

    <xsl:variable name="speakerIdTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'speakerIdTrack']/@value"/></xsl:variable>

    <xsl:variable name="licensePlateTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'licensePlateTrack']/@value"/></xsl:variable>
    <xsl:variable name="licensePlateColorTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'licensePlateColorTrack']/@value"/></xsl:variable>
    <xsl:variable name="licensePlateVehicleTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'licensePlateVehicleTrack']/@value"/></xsl:variable>
    <xsl:variable name="licensePlateImageTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'licensePlateImageTrack']/@value"/></xsl:variable>
    <xsl:variable name="licensePlateThumbnailTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'licensePlateThumbnailTrack']/@value"/></xsl:variable>

    <xsl:variable name="sceneAnalysisTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'sceneAnalysisTrack']/@value"/></xsl:variable>
    <xsl:variable name="sceneAnalysisImageTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'sceneAnalysisImageTrack']/@value"/></xsl:variable>
    <xsl:variable name="sceneAnalysisThumbnailTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'sceneAnalysisThumbnailTrack']/@value"/></xsl:variable>

    <xsl:variable name="surveillanceTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'surveillanceTrack']/@value"/></xsl:variable>
    <xsl:variable name="surveillanceImageTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'surveillanceImageTrack']/@value"/></xsl:variable>
    <xsl:variable name="surveillanceThumbnailTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'surveillanceThumbnailTrack']/@value"/></xsl:variable>
    <xsl:variable name="surveillanceCategory"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'surveillanceCategory']/@value"/></xsl:variable>

    <xsl:variable name="speechToTextTrack"><xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'speechToTextTrack']/@value"/></xsl:variable>

    <xsl:variable name="importantRecordId">
        <xsl:value-of select="/output/metadata/segment/importantRecord//id"/>
    </xsl:variable>

    <xsl:template match="/output">
        <xsl:choose>            
            <xsl:when test="not($speechToTextTrack = '')">
                <!-- transcript doesn't go to the events endpoint -->
                <xsl:text>[</xsl:text>
                <xsl:apply-templates select="results/track[@name=$speechToTextTrack]/record"/>
                <xsl:text>]</xsl:text>
            </xsl:when>
            <xsl:otherwise>
                <xsl:text>{</xsl:text>
                <xsl:text>"events": [</xsl:text>
                <xsl:if test="not($export = '')">
                    <!-- important record first so that export can use it's times -->
                    <xsl:apply-templates select="results/track[@name=$eventTrack]/record[.//id = $importantRecordId]"/>
                    <xsl:if test="results/track[@name=$ocrTrack]/record |
                                  results/track[@name=$faceTrack]/record |
                                  results/track[@name=$speakerIdTrack]/record |
                                  results/track[@name=$logoTrack]/record |
                                  results/track[@name=$licensePlateTrack]/record |
                                  results/track[@name=$sceneAnalysisTrack]/record |
                                  results/track[@name=$storyTrack]/record |
                                  results/track[@name=$surveillanceTrack]/record">
                        <xsl:text>,</xsl:text>
                    </xsl:if>
                </xsl:if>
                <!-- add the other tracks if present-->
                <xsl:apply-templates select="results/track[@name=$ocrTrack]/record/*[id = $importantRecordId]/.. |
                                            results/track[@name=$faceTrack]/record/*[id = $importantRecordId]/.. |
                                            results/track[@name=$speakerIdTrack]/record/*[id = $importantRecordId]/.. |
                                            results/track[@name=$logoTrack]/record/*[id = $importantRecordId]/.. |
                                            results/track[@name=$licensePlateTrack]/record/*[id = $importantRecordId]/.. |
                                            results/track[@name=$sceneAnalysisTrack]/record/*[id = $importantRecordId]/.. |
                                            results/track[@name=$storyTrack]/record/*[id = $importantRecordId]/.. |
                                            results/track[@name=$surveillanceTrack]/record[.//id = $importantRecordId]"/>
                <xsl:text>]</xsl:text>
                <xsl:if test="not($export = '')">
                    <xsl:text>, "export": { "destinationType": "idolContent"</xsl:text>
                    <xsl:if test="not($exportDatabase = '') and not($exportHostname = '') and not($exportPort = '')">
                        <xsl:text>,"idolContent":{"databaseName": "</xsl:text><xsl:value-of select="$exportDatabase"/><xsl:text>"</xsl:text>
                        <xsl:text>,"host": "</xsl:text><xsl:value-of select="$exportHostname"/><xsl:text>"</xsl:text>
                        <xsl:text>,"indexPort": "</xsl:text><xsl:value-of select="$exportPort"/><xsl:text>"}</xsl:text>
                    </xsl:if>
                    <xsl:text> }</xsl:text>
                </xsl:if>
                <xsl:text>}</xsl:text>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template match="record">
        <xsl:if test="position() > 1">
            <xsl:text>,</xsl:text>
        </xsl:if>
        <xsl:text>{</xsl:text>
        <xsl:text>"startTime": "</xsl:text><xsl:value-of select="timestamp/startTime/@iso8601"/><xsl:text>",</xsl:text>
        <xsl:text>"endTime": "</xsl:text><xsl:value-of select="timestamp/endTime/@iso8601"/><xsl:text>",</xsl:text>
        <xsl:choose>
          <xsl:when test="../@name=$surveillanceTrack">
            <xsl:apply-templates select="." mode="surveillance"/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:apply-templates/>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:text>}</xsl:text>
    </xsl:template>

    <xsl:template match="ProxyAndUUIDData">
        <xsl:text>{"path": "</xsl:text><xsl:value-of select="proxy/@url"/><xsl:text>",</xsl:text>
        <xsl:text>"mimeType": "</xsl:text><xsl:value-of select="proxy/@mimeType"/><xsl:text>",</xsl:text>
        <xsl:text>"width": "</xsl:text><xsl:value-of select="proxy/streams/videoStream/@width"/><xsl:text>",</xsl:text>
        <xsl:text>"height": "</xsl:text><xsl:value-of select="proxy/streams/videoStream/@height"/><xsl:text>"}</xsl:text>
    </xsl:template>

    <xsl:template match="OCRResult|OCRResultAndImage">
        <xsl:text>"type": "ocr",</xsl:text>
        <xsl:text>"text": "</xsl:text><xsl:value-of select="text"/><xsl:text>",</xsl:text>
        <xsl:text>"confidence": </xsl:text><xsl:value-of select="confidence"/><xsl:text>,</xsl:text>
        <xsl:variable name="recordId" select="id"/>
        <xsl:text>"image":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $ocrImageTrack]/record/ProxyAndUUIDData[id = $recordId]"/><xsl:text>,</xsl:text>
        <xsl:text>"thumbnail":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $ocrThumbnailTrack]/record/ProxyAndUUIDData[id = $recordId]"/>
    </xsl:template>

    <xsl:template match="FaceRecognitionResult|FaceRecognitionResultAndImage">
        <xsl:variable name="confidence">
            <xsl:choose>
                <xsl:when test="contains(identity/confidence, '.')">
                    <xsl:value-of select="substring-before(identity/confidence,'.')"/>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:value-of select="identity/confidence"/>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:variable>

        <xsl:text>"type": "face",</xsl:text>
        <xsl:text>"name": "</xsl:text><xsl:value-of select="identity/identifier"/><xsl:text>",</xsl:text>
        <xsl:text>"database": "</xsl:text><xsl:value-of select="identity/database"/><xsl:text>",</xsl:text>
        <xsl:text>"confidence": </xsl:text><xsl:value-of select="$confidence"/><xsl:text>,</xsl:text>
        <xsl:variable name="recordId" select="id"/>
        <xsl:text>"image":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $faceImageTrack]/record/ProxyAndUUIDData[id = $recordId]"/><xsl:text>,</xsl:text>
        <xsl:text>"thumbnail":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $faceThumbnailTrack]/record/ProxyAndUUIDData[id = $recordId]"/>
    </xsl:template>

    <xsl:template match="record" mode="surveillance">
      <xsl:variable name="category">
        <xsl:choose>
          <xsl:when test="$surveillanceCategory != ''">
            <xsl:value-of select="$surveillanceCategory"/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:variable name="tk" select="translate(.//trackname[../AlertStationaryResult|../AlertRegionResult|../AlertPathResult|../TripWiresResult], '_', ' ')" />
            <xsl:variable name="first" select="substring-before(concat($tk, ':'), ':')" />
            <xsl:variable name="rest" select="substring-after($tk, ':')" />
            <xsl:choose>
              <xsl:when test="$first='Surveillance' and $rest != ''">
                <xsl:value-of select="substring-before(concat($rest, ':'), ':')" />
              </xsl:when>
              <xsl:otherwise>
                <xsl:value-of select="$first" />
              </xsl:otherwise>
            </xsl:choose>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:text>"type": "surveillance",</xsl:text>
      <xsl:text>"category": "</xsl:text><xsl:value-of select="$category"/><xsl:text>",</xsl:text>
      <xsl:apply-templates select="(AlertRegionResult|TripWiresResult|AlertPathResult|AlertStationaryResult)[1]" mode="surveillance-alert"/>
      <xsl:apply-templates mode="surveillance"/>
      <xsl:variable name="startTime" select="timestamp/startTime"/>
      <xsl:variable name="recordId" select=".//id"/>
      <xsl:text>"image":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $surveillanceImageTrack]/record[timestamp/startTime = $startTime]/ProxyAndUUIDData[id = $recordId]"/><xsl:text>,</xsl:text>
      <xsl:text>"thumbnail":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $surveillanceThumbnailTrack]/record[timestamp/startTime = $startTime]/ProxyAndUUIDData[id = $recordId]"/>
    </xsl:template>

    <xsl:template match="AlertRegionResult" mode="surveillance-alert">
      <xsl:text>"alertType": "region",</xsl:text>
    </xsl:template>
    <xsl:template match="TripWiresResult" mode="surveillance-alert">
      <xsl:text>"alertType": "tripwire",</xsl:text>
    </xsl:template>
    <xsl:template match="AlertPathResult" mode="surveillance-alert">
      <xsl:text>"alertType": "path",</xsl:text>
    </xsl:template>
    <xsl:template match="AlertStationaryResult" mode="surveillance-alert">
      <xsl:text>"alertType": "stationary",</xsl:text>
    </xsl:template>

    <xsl:template match="ObjectClassRecognitionResult|ObjectClassRecognitionResultAndImage" mode="surveillance">
      <xsl:text>"detector": "</xsl:text><xsl:value-of select="classification/identifier" />
      <xsl:text>","confidence": </xsl:text><xsl:value-of select="classification/confidence" />
      <xsl:text>,</xsl:text>
    </xsl:template>
    <xsl:template match="NumberPlateResult|NumberPlateResultAndImage" mode="surveillance">
      <xsl:text>"detector": "numberplate",</xsl:text>
      <xsl:text>"confidence": </xsl:text><xsl:value-of select="numberplate/score" />
      <xsl:text>,</xsl:text>
    </xsl:template>
    <xsl:template match="FaceResult|FaceResultAndImage" mode="surveillance">
      <xsl:text>"detector": "face",</xsl:text>
    </xsl:template>

    <xsl:template match="ObjectRecognitionResult|ObjectRecognitionResultAndImage">
        <xsl:text>"type": "logo",</xsl:text>
        <xsl:text>"name": "</xsl:text><xsl:value-of select="identity/identifier"/><xsl:text>",</xsl:text>
        <xsl:text>"database": "</xsl:text><xsl:value-of select="identity/database"/><xsl:text>",</xsl:text>
        <xsl:text>"confidence": </xsl:text><xsl:value-of select="identity/confidence"/><xsl:text>,</xsl:text>
        <xsl:variable name="recordId" select="id"/>
        <xsl:text>"image":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $logoImageTrack]/record/ProxyAndUUIDData[id = $recordId]"/><xsl:text>,</xsl:text>
        <xsl:text>"thumbnail":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $logoThumbnailTrack]/record/ProxyAndUUIDData[id = $recordId]"/>
    </xsl:template>

    <xsl:template match="SpeakerIdResult">
        <xsl:text>"type": "speaker",</xsl:text>
        <xsl:text>"name": "</xsl:text><xsl:value-of select="speakerName"/><xsl:text>",</xsl:text>
        <xsl:text>"confidence": </xsl:text><xsl:choose><xsl:when test="identity/confidence"><xsl:value-of select="identity/confidence"/></xsl:when>
                                                       <xsl:otherwise><xsl:text>0</xsl:text></xsl:otherwise></xsl:choose>
                                           <xsl:text>,</xsl:text>
        <xsl:text>"gender": "</xsl:text><xsl:value-of select="gender"/><xsl:text>"</xsl:text>
    </xsl:template>

    <xsl:template match="SpeechToTextResult">
        <xsl:text>"text": "</xsl:text><xsl:value-of select="text"/><xsl:text>",</xsl:text>
        <xsl:text>"confidence": </xsl:text><xsl:value-of select="confidence"/>
    </xsl:template>

    <!-- License Plate -->
    <xsl:template match="NumberPlateResult|NumberPlateResultAndImage">
        <xsl:text>"type": "licensePlate",</xsl:text>
        <xsl:text>"rawRead": "</xsl:text><xsl:value-of select="numberplate/rawread"/><xsl:text>",</xsl:text>
        <xsl:text>"origin": "</xsl:text><xsl:apply-templates select="numberplate/country"/><xsl:text>",</xsl:text>
        <xsl:text>"shape": "</xsl:text><xsl:value-of select="numberplate/platetype"/><xsl:text>",</xsl:text>
        <xsl:text>"confidence": </xsl:text> <xsl:value-of select="numberplate/score"/><xsl:text>,</xsl:text>

        <xsl:variable name="recordId" select="id"/>
        <xsl:text>"image":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $licensePlateImageTrack]/record/ProxyAndUUIDData[id = $recordId]"/><xsl:text>,</xsl:text>
        <xsl:text>"thumbnail":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $licensePlateThumbnailTrack]/record/ProxyAndUUIDData[id = $recordId]"/><xsl:text>,</xsl:text>
        <xsl:if test="not($licensePlateVehicleTrack = '')" >
        <xsl:apply-templates select="/output/results/track[@name = $licensePlateVehicleTrack]/record/VehicleModelResult[id = $recordId]"/><xsl:text>,</xsl:text>
        </xsl:if>
        <xsl:text>"reads": [</xsl:text><xsl:apply-templates select="numberplate/subread | numberplate/plateread"/><xsl:text>]</xsl:text>
        <xsl:if test="not($licensePlateColorTrack = '')">
        <xsl:text>,</xsl:text><xsl:apply-templates select="/output/results/track[@name = $licensePlateColorTrack]/record/ColorClusterResult[id = $recordId]"/>
        </xsl:if>
    </xsl:template>

    <xsl:template match="country">
        <xsl:value-of select="."/>
        <xsl:if test="../state != ''">
            <xsl:text>-</xsl:text><xsl:value-of select="../state"/>
        </xsl:if>
    </xsl:template>

    <xsl:template match="VehicleModelResult">
        <xsl:text>"vehicleMake": "</xsl:text><xsl:value-of select="vehiclemake"/><xsl:text>",</xsl:text>
        <xsl:text>"vehicleMakeConfidence": </xsl:text><xsl:value-of select="vehiclemakescore"/>
    </xsl:template>

    <xsl:template match="plateread|subread" name="tokenize">
        <xsl:param name="text" select="."/>
        <xsl:param name="separator" select="'-'"/>
        <xsl:choose>
            <xsl:when test="not(contains($text, $separator))">
                <xsl:call-template name="licenseplateread">
                    <xsl:with-param name="text" select="$text"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="licenseplateread">
                    <xsl:with-param name="text" select="substring-before($text, $separator)"/>
                </xsl:call-template>

                <xsl:call-template name="tokenize">
                    <xsl:with-param name="text" select="substring-after($text, $separator)"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="licenseplateread">
        <xsl:param name="text"/>
        <xsl:if test="$text !=''">
            <xsl:if test="position() > 1">
                <xsl:text>,</xsl:text>
            </xsl:if>
            <xsl:text>{"text": "</xsl:text><xsl:value-of select="$text"/><xsl:text>"}</xsl:text>
        </xsl:if>
    </xsl:template>

    <xsl:template match="ColorClusterResult">
        <xsl:text>"vehicleColor": {</xsl:text>
        <xsl:text>"colorSpace": "</xsl:text><xsl:value-of select="colorspace"/><xsl:text>",</xsl:text>

        <xsl:variable name="maxProp">
            <xsl:for-each select="cluster/proportion">
                <xsl:sort data-type="number" order="descending"/>
                <xsl:if test="position()=1"><xsl:value-of select="."/></xsl:if>
            </xsl:for-each>
        </xsl:variable>
        <xsl:apply-templates select="cluster[proportion=$maxProp]"/>
        <xsl:text>}</xsl:text>
    </xsl:template>

    <xsl:template match="cluster">
        <xsl:text>"name": "</xsl:text><xsl:value-of select="colorname"/><xsl:text>",</xsl:text>
        <xsl:text>"proportion": </xsl:text><xsl:value-of select="round(proportion)"/><xsl:text>,</xsl:text>
        <xsl:call-template name="splitColors">
            <xsl:with-param name="text" select="color"/>
        </xsl:call-template>
    </xsl:template>

    <xsl:template name="splitColors">
        <xsl:param name="text" select="."/>
        <xsl:param name="id" select="'r g b'"/>
        <xsl:variable name="separator" select="' '"/>

        <xsl:choose>
            <xsl:when test="not(contains($text, $separator))">
                <xsl:call-template name="oneColor">
                    <xsl:with-param name="text" select="$text"/>
                    <xsl:with-param name="id" select="$id"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="oneColor">
                    <xsl:with-param name="text" select="substring-before($text, $separator)"/>
                    <xsl:with-param name="id" select="substring-before($id, $separator)"/>
                </xsl:call-template><xsl:text>,</xsl:text>

                <xsl:call-template name="splitColors">
                    <xsl:with-param name="text" select="substring-after($text, $separator)"/>
                    <xsl:with-param name="id" select="substring-after($id, $separator)"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="oneColor">
        <xsl:param name="text"/>
        <xsl:param name="id"/>

        <xsl:if test="$text !=''">
            <xsl:text>"</xsl:text><xsl:value-of select="$id"/><xsl:text>": </xsl:text><xsl:value-of select="$text"/>
        </xsl:if>
    </xsl:template>

    <!-- Scene Analysis -->
    <xsl:template match="SceneAnalysisResult|SceneAnalysisResultAndImage">
        <xsl:text>"type": "sceneAnalysis",</xsl:text>
        <xsl:text>"category": "</xsl:text><xsl:value-of select="object/alarm/category"/><xsl:text>",</xsl:text>
        <xsl:text>"confidence": </xsl:text><xsl:value-of select="object/alarm/score"/><xsl:text>,</xsl:text>
        <xsl:variable name="recordId" select="id"/>
        <xsl:text>"image":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $sceneAnalysisImageTrack]/record/ProxyAndUUIDData[id = $recordId]"/><xsl:text>,</xsl:text>
        <xsl:text>"thumbnail":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $sceneAnalysisThumbnailTrack]/record/ProxyAndUUIDData[id = $recordId]"/>
    </xsl:template>

    <!-- Story -->
    <xsl:template match="NewsSegmentationResult">
        <xsl:text>"type": "story",</xsl:text>
        <xsl:text>"terms": [</xsl:text><xsl:apply-templates select="terms/term"/><xsl:text>],</xsl:text>
        <xsl:variable name="recordId" select="id"/>
        <xsl:text>"image":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $storyImageTrack]/record/ProxyAndUUIDData[id = $recordId]"/><xsl:text>,</xsl:text>
        <xsl:text>"thumbnail":</xsl:text><xsl:apply-templates select="/output/results/track[@name = $storyThumbnailTrack]/record/ProxyAndUUIDData[id = $recordId]"/>
    </xsl:template>

    <xsl:template match="term">
        <xsl:if test="position() > 1">
            <xsl:text>,</xsl:text>
        </xsl:if>
        <xsl:text>{ "text": "</xsl:text><xsl:value-of select="text"/><xsl:text>",</xsl:text>
        <xsl:text>"weight": </xsl:text><xsl:value-of select="weight"/><xsl:text> }</xsl:text>
    </xsl:template>

    <!-- DO NOTHING -->
    <xsl:template match="timestamp" />
    <xsl:template match="trackname" />
    <xsl:template match="text()" mode="surveillance"/>

</xsl:stylesheet>
