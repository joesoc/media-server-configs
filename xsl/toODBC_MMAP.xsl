<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0" xmlns:xs="http://www.w3.org/2001/XMLSchema">
    <xsl:output method="text" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>
    <xsl:strip-space elements="*" />

    <xsl:variable name="importantRecordId">
    <xsl:choose>
        <xsl:when test="not(/output/metadata/segment/importantRecord//id)">
            <xsl:value-of select="/output/metadata/segment/uuid"/>
        </xsl:when>
        <xsl:otherwise>
            <xsl:value-of select="/output/metadata/segment/importantRecord//id"/>
        </xsl:otherwise>
    </xsl:choose>
    </xsl:variable>
    <xsl:variable name="stream">
        <xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'stream']/@value"/>
    </xsl:variable>
    <xsl:variable name="eventTrack">
        <xsl:value-of select="/output/metadata/engineDetails/config/eventTrack"/>
    </xsl:variable>
    <xsl:variable name="dataTrack">
        <xsl:call-template name="string-replace-all">
            <xsl:with-param name="text" select="$eventTrack"/>
            <xsl:with-param name="replace">Result</xsl:with-param>
            <xsl:with-param name="by">Data</xsl:with-param>
        </xsl:call-template>
    </xsl:variable>
    <xsl:variable name="imageTrack">
        <xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'imageTrack']/@value"/>
    </xsl:variable>
    <xsl:variable name="thumbnailTrack">
        <xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'thumbnailTrack']/@value"/>
    </xsl:variable>

    <xsl:variable name="entryType">
        <xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'entryType']/@value"/>
    </xsl:variable>

    <!-- Replace all occurrences of a pattern within a string -->
    <xsl:template name="string-replace-all">
        <xsl:param name="text"/>
        <xsl:param name="replace"/>
        <xsl:param name="by"/>
        <xsl:choose>
            <xsl:when test="$text = '' or $replace = ''or not($replace)">
                <!-- Prevent hanging -->
                <xsl:value-of select="$text"/>
            </xsl:when>
            <xsl:when test="contains($text, $replace)">
                <xsl:value-of select="substring-before($text,$replace)"/>
                <xsl:value-of select="$by"/>
                <xsl:call-template name="string-replace-all">
                    <xsl:with-param name="text" select="substring-after($text,$replace)"/>
                    <xsl:with-param name="replace" select="$replace"/>
                    <xsl:with-param name="by" select="$by"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$text"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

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

    <xsl:variable name="delimiter"><xsl:text>&#9;</xsl:text></xsl:variable>
    <xsl:variable name="newLine"><xsl:text>&#10;</xsl:text></xsl:variable>
    <xsl:variable name="intType"><xsl:text>int</xsl:text><xsl:value-of select="$delimiter"/></xsl:variable>
    <xsl:variable name="bigintType"><xsl:text>bigint</xsl:text><xsl:value-of select="$delimiter"/></xsl:variable>
    <xsl:variable name="doubleType"><xsl:text>double</xsl:text><xsl:value-of select="$delimiter"/></xsl:variable>
    <xsl:variable name="stringType"><xsl:text>string</xsl:text><xsl:value-of select="$delimiter"/></xsl:variable>
    <xsl:variable name="blobType"><xsl:text>blob</xsl:text><xsl:value-of select="$delimiter"/></xsl:variable>
    <xsl:variable name="endTransaction"><xsl:text>==END==</xsl:text></xsl:variable>

    <xsl:template match="/output">
        <xsl:variable name="image">
        <xsl:choose>
            <xsl:when test="results/track[@name = $imageTrack]/record/ProxyAndUUIDData[id = $importantRecordId]">
                <xsl:apply-templates select="results/track[@name = $imageTrack]/record/ProxyAndUUIDData[id = $importantRecordId]"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:apply-templates select="results/track[@name = $imageTrack]/record[1]/ProxyAndUUIDData"/>
            </xsl:otherwise>
        </xsl:choose>
        </xsl:variable>
        <xsl:variable name="thumbnail">
            <xsl:choose>
                <xsl:when test="results/track[@name = $imageTrack]/record/ProxyAndUUIDData[id = $importantRecordId]">
                    <xsl:apply-templates select="results/track[@name = $thumbnailTrack]/record/ProxyAndUUIDData[id = $importantRecordId]"/>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:apply-templates select="results/track[@name = $thumbnailTrack]/record[1]/ProxyAndUUIDData"/>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:variable>
        <xsl:choose>
            <xsl:when test="/output/metadata/engineDetails/config/mode = 'time'">
                <xsl:text>This XSL will not work in time mode</xsl:text>
            </xsl:when>
            <xsl:otherwise>
                <xsl:apply-templates select="metadata/segment/importantRecord">
                    <xsl:with-param name="thumbnail" select="$thumbnail"/>
                    <xsl:with-param name="image" select="$image"/>
                </xsl:apply-templates>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template match="ProxyAndUUIDData">
        <xsl:value-of select="$intType"/><xsl:value-of select="proxy/streams/videoStream/@width"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$intType"/><xsl:value-of select="proxy/streams/videoStream/@height"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="proxy/@mimeType"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="proxy/@url"/>
    </xsl:template>

    <xsl:template match="importantRecord">
        <xsl:param name="image"/>
        <xsl:param name="thumbnail"/>
        <xsl:text>insert into videoEvent(id, startTime, endTime, stream, type) VALUES (?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="$importantRecordId"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:call-template name="adaptISO"><xsl:with-param name="iso" select="timestamp/startTime/@iso8601"/></xsl:call-template><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:call-template name="adaptISO"><xsl:with-param name="iso" select="timestamp/endTime/@iso8601"/></xsl:call-template><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="$stream"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="$entryType"/>
        <xsl:value-of select="$newLine"/>
        <xsl:apply-templates>
            <xsl:with-param name="thumbnail" select="$thumbnail"/>
            <xsl:with-param name="image" select="$image"/>
        </xsl:apply-templates>
    </xsl:template>

    <xsl:template name="adaptISO">
        <xsl:param name="iso"/>

        <xsl:choose>
            <xsl:when test="string-length($iso) &gt; 23">
                <xsl:value-of select="substring($iso, 1, 23)"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="substring($iso, 1, 19)"/>
            </xsl:otherwise>
        </xsl:choose>
        <xsl:text>+00:00</xsl:text>
    </xsl:template>

    <!-- DO NOTHING! -->
    <xsl:template match="timestamp"/>
    <xsl:template match="trackname"/>

    <xsl:template match="FaceRecognitionResult|FaceRecognitionResultAndImage">
        <xsl:param name="image"/>
        <xsl:param name="thumbnail"/>
        <xsl:text>insert into face(id, confidence, database, name, imageWidth, imageHeight, imageMimeType, imagePath, thumbnailWidth, thumbnailHeight, thumbnailMimeType, thumbnailPath) values(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="$importantRecordId"/><xsl:value-of select="$delimiter"/>
        <!--In case identity doesn't have any children, records should be filtered out by ESP Engine-->
        <xsl:choose>
            <!--Confidence is a float and we want an integer, but x.00 will be converted to x, in this case substring will return an empty string-->
            <xsl:when test="contains(identity/confidence, '.')">
                <xsl:value-of select="$intType"/><xsl:value-of select="substring-before(identity/confidence,'.')"/><xsl:value-of select="$delimiter"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$intType"/><xsl:value-of select="identity/confidence"/><xsl:value-of select="$delimiter"/>
            </xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="$stringType"/><xsl:value-of select="identity/database"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="identity/identifier"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$image"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$thumbnail"/>
        <xsl:value-of select="$newLine"/>
        <xsl:value-of select="$endTransaction"/>
    </xsl:template>

    <xsl:template match="FaceResult">
        <xsl:param name="image"/>
        <xsl:param name="thumbnail"/>
        <xsl:text>insert into face(id, imageWidth, imageHeight, imageMimeType, imagePath, thumbnailWidth, thumbnailHeight, thumbnailMimeType, thumbnailPath) values(?, ?, ?, ?, ?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="$importantRecordId"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$image"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$thumbnail"/>
        <xsl:value-of select="$newLine"/>
        <xsl:value-of select="$endTransaction"/>
    </xsl:template>

    <xsl:template match="SpeakerIdResult">
        <xsl:text>insert into speaker(id, confidence, gender, name) VALUES (?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="$importantRecordId"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$intType"/><xsl:value-of select="identity/confidence"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="gender"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/>
        <xsl:call-template name="string-after-last">
            <xsl:with-param name="text" select="speakerName"/>
            <xsl:with-param name="str">/</xsl:with-param>
        </xsl:call-template>
        <xsl:value-of select="$newLine"/>
        <!--Pushing all the words paired with this speaker-->
        <xsl:apply-templates select="/output/results/track[@name = 'SpeechToTextAnalysis.Result']/record/SpeechToTextResult">
            <xsl:with-param name="speakerStartTime" select="../timestamp/startTime"/>
        </xsl:apply-templates>
        <xsl:value-of select="$endTransaction"/>
    </xsl:template>

    <xsl:template match="SpeechToTextResult">
        <xsl:param name="speakerStartTime"/>
        <!--In case the word is a default error string or has starttime less than the speaker starttime discard it-->
        <xsl:if test="$speakerStartTime &lt;= ../timestamp/startTime">
            <xsl:text>insert into word(id, stream, startTime, endTime, confidence, text) VALUES (?, ?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
            <xsl:value-of select="$stringType"/><xsl:value-of select="id"/><xsl:value-of select="$delimiter"/>
            <xsl:value-of select="$stringType"/><xsl:value-of select="$stream"/><xsl:value-of select="$delimiter"/>
            <xsl:value-of select="$stringType"/><xsl:value-of select="substring(../timestamp/startTime/@iso8601, 1, 23)"/><xsl:text>+00:00</xsl:text><xsl:value-of select="$delimiter"/>
            <xsl:value-of select="$stringType"/><xsl:value-of select="substring(../timestamp/endTime/@iso8601, 1, 23)"/><xsl:text>+00:00</xsl:text><xsl:value-of select="$delimiter"/>
            <xsl:value-of select="$intType"/><xsl:value-of select="confidence"/><xsl:value-of select="$delimiter"/>
            <xsl:value-of select="$stringType"/><xsl:value-of select="text"/>
            <xsl:value-of select="$newLine"/>
        </xsl:if>
    </xsl:template>

    <xsl:template match="NewsSegmentationResult">
        <xsl:param name="image"/>
        <xsl:param name="thumbnail"/>
        <xsl:text>insert into story(id, imageWidth, imageHeight, imageMimeType, imagePath, thumbnailWidth, thumbnailHeight, thumbnailMimeType, thumbnailPath) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="$importantRecordId"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$image"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$thumbnail"/><xsl:value-of select="$newLine"/>
        <xsl:apply-templates select="terms/term"/>
        <xsl:value-of select="$endTransaction"/>
    </xsl:template>

    <xsl:template match="term">
        <xsl:text>insert into storyTerm(text, weight, story) VALUES (?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="text"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$intType"/><xsl:value-of select="weight"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="$importantRecordId"/><xsl:value-of select="$newLine"/>
    </xsl:template>

    <xsl:template match="ObjectRecognitionResult|ObjectRecognitionResultAndImage">
        <xsl:param name="image"/>
        <xsl:param name="thumbnail"/>
        <xsl:text>insert into logo(id, confidence, database, name, imageWidth, imageHeight, imageMimeType, imagePath, thumbnailWidth, thumbnailHeight, thumbnailMimeType, thumbnailPath) values(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="$importantRecordId"/><xsl:value-of select="$delimiter"/>
        <!--In case identity doesn't have any children, records should be filtered out by ESP Engine-->
        <xsl:value-of select="$intType"/><xsl:value-of select="identity/confidence"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="identity/database"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="identity/identifier"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$image"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$thumbnail"/>
        <xsl:value-of select="$newLine"/>
        <xsl:value-of select="$endTransaction"/>
    </xsl:template>

    <xsl:template match="OCRResult|OCRResultAndImage">
        <xsl:param name="image"/>
        <xsl:param name="thumbnail"/>
        <xsl:text>insert into ocr(id, confidence, text, imageWidth, imageHeight, imageMimeType, imagePath, thumbnailWidth, thumbnailHeight, thumbnailMimeType, thumbnailPath) values(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="$importantRecordId"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$intType"/><xsl:value-of select="confidence"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="text"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$image"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$thumbnail"/>
        <xsl:value-of select="$newLine"/>
        <xsl:value-of select="$endTransaction"/>
    </xsl:template>

    <xsl:template match="SceneAnalysisResult|SceneAnalysisResultAndImage">
        <xsl:param name="image"/>
        <xsl:param name="thumbnail"/>

        <xsl:text>insert into sceneanalysis(id, category, confidence, imageWidth, imageHeight, imageMimeType, imagePath, thumbnailWidth, thumbnailHeight, thumbnailMimeType, thumbnailPath) values(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="$importantRecordId"/><xsl:value-of select="$delimiter"/>

        <xsl:value-of select="$stringType"/><xsl:value-of select="object/alarm/category"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$intType"/><xsl:value-of select="object/alarm/score"/><xsl:value-of select="$delimiter"/>

        <xsl:value-of select="$image"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$thumbnail"/>
        <xsl:value-of select="$newLine"/>
        <xsl:value-of select="$endTransaction"/>
    </xsl:template>

    <xsl:template match="NumberPlateResult|NumberPlateResultAndImage">
        <xsl:param name="image"/>
        <xsl:param name="thumbnail"/>

        <xsl:variable name="id">
            <xsl:value-of select="id"/>
        </xsl:variable>

        <xsl:choose>
            <xsl:when test="/output/results/track/record/VehicleModelResult/id = $id">
                <xsl:choose>
                    <xsl:when test="/output/results/track/record/ColorClusterResult/id = $id">
                        <xsl:text>insert into licenseplate(id, confidence, origin, rawRead, shape, vehicleMakeConfidence, vehicleMake, vehicleColorSpace, vehicleColor1, vehicleColor2, vehicleColor3, vehicleColorName, vehicleColorProportion, imageWidth, imageHeight, imageMimeType, imagePath, thumbnailWidth, thumbnailHeight, thumbnailMimeType, thumbnailPath) values(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:text>insert into licenseplate(id, confidence, origin, rawRead, shape, vehicleMakeConfidence, vehicleMake, imageWidth, imageHeight, imageMimeType, imagePath, thumbnailWidth, thumbnailHeight, thumbnailMimeType, thumbnailPath) values(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:when>
            <xsl:otherwise>
                <xsl:choose>
                    <xsl:when test="/output/results/track/record/ColorClusterResult/id = $id">
                        <xsl:text>insert into licenseplate(id, confidence, origin, rawRead, shape, vehicleColorSpace, vehicleColor1, vehicleColor2, vehicleColor3, vehicleColorName, vehicleColorProportion, imageWidth, imageHeight, imageMimeType, imagePath, thumbnailWidth, thumbnailHeight, thumbnailMimeType, thumbnailPath) values(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:text>insert into licenseplate(id, confidence, origin, rawRead, shape, imageWidth, imageHeight, imageMimeType, imagePath, thumbnailWidth, thumbnailHeight, thumbnailMimeType, thumbnailPath) values(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:otherwise>
        </xsl:choose>

        <xsl:value-of select="$stringType"/><xsl:value-of select="$importantRecordId"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$intType"/><xsl:value-of select="numberplate/score"/><xsl:value-of select="$delimiter"/>

        <xsl:apply-templates select="numberplate/country"/>

        <xsl:value-of select="$stringType"/><xsl:value-of select="numberplate/rawread"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="numberplate/platetype"/><xsl:value-of select="$delimiter"/>

        <!-- Explicitly assume we only ever get at most 1 VehicleModelResult/ColorClusterResult per NumberPlateResult -->
        <xsl:apply-templates select="/output/results/track/record/VehicleModelResult[id = $id]"/>
        <xsl:apply-templates select="/output/results/track/record/ColorClusterResult[id = $id]"/>

        <xsl:value-of select="$image"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$thumbnail"/>
        <xsl:value-of select="$newLine"/>

        <xsl:apply-templates select="numberplate/subread"/>
        <xsl:apply-templates select="numberplate/plateread"/>
        
        <xsl:value-of select="$endTransaction"/>
    </xsl:template>

    <xsl:template match="country">
        <xsl:value-of select="$stringType"/><xsl:value-of select="."/>
        <xsl:if test="../state != ''">
            <xsl:text>-</xsl:text><xsl:value-of select="../state"/>
        </xsl:if>
        <xsl:value-of select="$delimiter"/>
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
            <xsl:text>insert into licenseplateread(text, licenseplate) values(?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
            <xsl:value-of select="$stringType"/><xsl:value-of select="$text"/><xsl:value-of select="$delimiter"/>
            <xsl:value-of select="$stringType"/><xsl:value-of select="$importantRecordId"/>
            <xsl:value-of select="$newLine"/>
        </xsl:if>
    </xsl:template>

    <xsl:template match="VehicleModelResult">
        <xsl:value-of select="$intType"/><xsl:value-of select="vehiclemakescore"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/>
        <xsl:choose>
            <xsl:when test="vehiclemake != ''">
                <xsl:value-of select="vehiclemake"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:text>null</xsl:text>
            </xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="$delimiter"/>
    </xsl:template>

    <xsl:template match="ColorClusterResult">
        <xsl:variable name="maxProp">
            <xsl:for-each select="cluster/proportion">
                <xsl:sort data-type="number" order="descending"/>
                <xsl:if test="position()=1"><xsl:value-of select="."/></xsl:if>
            </xsl:for-each>
        </xsl:variable>

        <xsl:value-of select="$stringType"/><xsl:value-of select="colorspace"/><xsl:value-of select="$delimiter"/>
        <xsl:apply-templates select="cluster[proportion=$maxProp]"/>
    </xsl:template>

    <xsl:template match="cluster">
        <xsl:call-template name="splitColors">
            <xsl:with-param name="text" select="color"/>
        </xsl:call-template>

        <xsl:value-of select="$stringType"/><xsl:value-of select="colorname"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$intType"/><xsl:value-of select="round(proportion)"/><xsl:value-of select="$delimiter"/>
    </xsl:template>

    <xsl:template name="splitColors">
        <xsl:param name="text" select="."/>
        <xsl:param name="separator" select="' '"/>
        <xsl:choose>
            <xsl:when test="not(contains($text, $separator))">
                <xsl:call-template name="oneColor">
                    <xsl:with-param name="text" select="$text"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="oneColor">
                    <xsl:with-param name="text" select="substring-before($text, $separator)"/>
                </xsl:call-template>

                <xsl:call-template name="splitColors">
                    <xsl:with-param name="text" select="substring-after($text, $separator)"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="oneColor">
        <xsl:param name="text"/>

        <xsl:if test="$text !=''">
            <xsl:value-of select="$intType"/><xsl:value-of select="$text"/><xsl:value-of select="$delimiter"/>
        </xsl:if>
    </xsl:template>
</xsl:stylesheet>