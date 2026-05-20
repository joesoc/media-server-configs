<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0" xmlns:xs="http://www.w3.org/2001/XMLSchema">
    <xsl:output method="text" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>
    <xsl:strip-space elements="*" />

    <!-- Fixed Text Variables -->

    <xsl:variable name="delimiter"><xsl:text>&#9;</xsl:text></xsl:variable> <!--Tab (\t)-->
    <xsl:variable name="newLine"><xsl:text>&#10;</xsl:text></xsl:variable>  <!--Newline (\n)-->

    <xsl:variable name="intType">
        <xsl:call-template name="putTabs">
            <xsl:with-param name="text">int</xsl:with-param>
        </xsl:call-template>
    </xsl:variable>

    <xsl:variable name="bigintType">
        <xsl:call-template name="putTabs">
            <xsl:with-param name="text">bigint</xsl:with-param>
        </xsl:call-template>
    </xsl:variable>

    <xsl:variable name="doubleType">
        <xsl:call-template name="putTabs">
            <xsl:with-param name="text">double</xsl:with-param>
        </xsl:call-template>
    </xsl:variable>

    <xsl:variable name="stringType">
        <xsl:call-template name="putTabs">
            <xsl:with-param name="text">string</xsl:with-param>
        </xsl:call-template>
    </xsl:variable>

    <xsl:variable name="endTransaction">
        <xsl:text>==END==</xsl:text>
    </xsl:variable>

    <xsl:template name="putTabs">
        <xsl:param name="text"/>
        <xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$text"/>
        <xsl:value-of select="$delimiter"/>
    </xsl:template>

    <!-- Insert Into Segment Table -->

    <xsl:variable name="segId"><xsl:value-of select="/output/metadata/segment/uuid"/></xsl:variable>

    <xsl:template match="/output">
        <xsl:apply-templates select="metadata"/>
        <xsl:apply-templates select="results/track/record/NumberPlateResult"/>
        <xsl:apply-templates select="results/track/record/OCRResult"/>
        <xsl:apply-templates select="results/track/record/SceneAnalysisResult"/>
        <xsl:apply-templates select="results/track/record/SpeechToTextResult"/>
        <xsl:value-of select="$endTransaction"/>
    </xsl:template>

    <xsl:template match="metadata">
        <xsl:text>insert into segment(uuid, sessionToken, startTime, endTime, outUrl, outPath) </xsl:text>
        <xsl:text>VALUES (?, ?, ?, ?, ?, ?);</xsl:text>
        <xsl:value-of select="$stringType"/>
        <xsl:value-of select="$segId"/>

        <xsl:value-of select="$stringType"/>
        <xsl:value-of select="session/token"/>

        <xsl:value-of select="$bigintType"/>
        <xsl:value-of select="segment/startTime"/>

        <xsl:value-of select="$bigintType"/>
        <xsl:value-of select="segment/endTime"/>

        <xsl:value-of select="$stringType"/>
        <xsl:value-of select="/output/results/track[@name = 'mpegEncode.Proxy']/record/ProxyAndUUIDData/proxy/@url"/>

        <xsl:value-of select="$stringType"/>
        <xsl:value-of select="/output/results/track[@name = 'mpegEncode.Proxy']/record/ProxyAndUUIDData/proxy/@path"/>
        <xsl:value-of select="$newLine"/>
    </xsl:template>

    <!-- Insert Into Speech/OCR Tables -->

    <xsl:template match="NumberPlateResult">
        <xsl:text>insert into numberplate(score, country, plateread) </xsl:text>
        <xsl:text>VALUES (?, ?, ?);</xsl:text>

        <xsl:value-of select="$intType"/>
        <xsl:value-of select="numberplate/score"/>

        <xsl:value-of select="$stringType"/>
        <xsl:value-of select="numberplate/country"/>

        <xsl:value-of select="$stringType"/>
        <xsl:value-of select="numberplate/plateread"/>

        <xsl:value-of select="$newLine"/>
    </xsl:template>

    <xsl:template match="OCRResult">
        <xsl:text>insert into ocr(segmentId, startTime, duration, text, confidence, regionLeft, regionTop, regionWidth, regionHeight) </xsl:text>
        <xsl:text>VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);</xsl:text>
        <xsl:value-of select="$stringType"/>
        <xsl:value-of select="$segId"/>

        <xsl:apply-templates select="../timestamp"/>

        <xsl:value-of select="$stringType"/>
        <xsl:value-of select="text"/>

        <xsl:value-of select="$doubleType"/>
        <xsl:value-of select="confidence"/>

        <xsl:value-of select="$intType"/>
        <xsl:value-of select="region/left"/>

        <xsl:value-of select="$intType"/>
        <xsl:value-of select="region/top"/>

        <xsl:value-of select="$intType"/>
        <xsl:value-of select="region/width"/>

        <xsl:value-of select="$intType"/>
        <xsl:value-of select="region/height"/>

        <xsl:value-of select="$newLine"/>
    </xsl:template>

    <xsl:template match="SceneAnalysisResult">
        <xsl:text>insert into sceneanalysis(category, score, x, y) </xsl:text>
        <xsl:text>VALUES (?, ?, ?, ?);</xsl:text>

        <xsl:value-of select="$stringType"/>
        <xsl:value-of select="object/alarm/category"/>

        <xsl:value-of select="$intType"/>
        <xsl:value-of select="object/alarm/score"/>

        <xsl:value-of select="$intType"/>
        <xsl:value-of select="object/center/x"/>

        <xsl:value-of select="$intType"/>
        <xsl:value-of select="object/center/y"/>

        <xsl:value-of select="$newLine"/>
    </xsl:template>

    <xsl:template match="SpeechToTextResult">
        <xsl:text>insert into speech(segmentId, startTime, duration, text, confidence) </xsl:text>
        <xsl:text>VALUES (?, ?, ?, ?, ?);</xsl:text>
        <xsl:value-of select="$stringType"/>
        <xsl:value-of select="$segId"/>

        <xsl:apply-templates select="../timestamp"/>

        <xsl:value-of select="$stringType"/>
        <xsl:value-of select="text"/>

        <xsl:value-of select="$doubleType"/>
        <xsl:value-of select="confidence"/>

        <xsl:value-of select="$newLine"/>
    </xsl:template>

    <xsl:template match="timestamp">
        <xsl:value-of select="$bigintType"/>
        <xsl:value-of select="startTime"/>

        <xsl:value-of select="$bigintType"/>
        <xsl:value-of select="duration"/>
    </xsl:template>

</xsl:stylesheet>
