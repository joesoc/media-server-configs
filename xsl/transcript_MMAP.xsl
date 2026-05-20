<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0" xmlns:xs="http://www.w3.org/2001/XMLSchema">
    <xsl:output method="text" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>
    <xsl:strip-space elements="*" />

    <xsl:variable name="delimiter"><xsl:text>&#9;</xsl:text></xsl:variable>
    <xsl:variable name="newLine"><xsl:text>&#10;</xsl:text></xsl:variable>
    <xsl:variable name="intType"><xsl:text>int</xsl:text><xsl:value-of select="$delimiter"/></xsl:variable>
    <xsl:variable name="bigintType"><xsl:text>bigint</xsl:text><xsl:value-of select="$delimiter"/></xsl:variable>
    <xsl:variable name="doubleType"><xsl:text>double</xsl:text><xsl:value-of select="$delimiter"/></xsl:variable>
    <xsl:variable name="stringType"><xsl:text>string</xsl:text><xsl:value-of select="$delimiter"/></xsl:variable>
    <xsl:variable name="blobType"><xsl:text>blob</xsl:text><xsl:value-of select="$delimiter"/></xsl:variable>
    <xsl:variable name="endTransaction"><xsl:text>==END==</xsl:text></xsl:variable>

    <xsl:variable name="streamID">
        <xsl:choose>
            <xsl:when test="/output/metadata/engineDetails/labels/label[@name = 'stream']/@value != ''">
                <xsl:value-of select="/output/metadata/engineDetails/labels/label[@name = 'stream']/@value"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="/output/results/track[@name='RollingBufferEncode.Proxy']/record/ProxyAndUUIDData/proxy/@url"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:variable>

    <xsl:variable name="segmentStartTime">
        <xsl:value-of select="/output/metadata/segment/startTime"/>
    </xsl:variable>

    <xsl:template match="/output">
        <xsl:apply-templates select="results/track/xs:schema/xs:complexType"/>
    </xsl:template>

    <!--DO NOTHING-->
    <xsl:template match="xs:complexType[@name!='SpeechToTextResult']"/>

    <xsl:template match="xs:complexType[@name='SpeechToTextResult']">
        <xsl:for-each select="../../record">
            <xsl:if test="timestamp/startTime &gt;= $segmentStartTime and SpeechToTextResult/text != '-- NO TRANSCRIPTION --'">
                <xsl:text>insert into word(id, stream, endTime, startTime, confidence, text) VALUES (?, ?, ?, ?, ?, ?);</xsl:text><xsl:value-of select="$delimiter"/>
                <xsl:value-of select="$stringType"/><xsl:value-of select="SpeechToTextResult/id"/><xsl:value-of select="$delimiter"/>
                <xsl:value-of select="$stringType"/><xsl:value-of select="$streamID"/><xsl:value-of select="$delimiter"/>
                <xsl:apply-templates select="timestamp"/>
                <xsl:apply-templates select="trackname"/>
                <xsl:apply-templates select="SpeechToTextResult"/><xsl:value-of select="$newLine"/>
                <xsl:value-of select="$endTransaction"/>
                <xsl:if test="position() &lt; last()">
                    <xsl:value-of select="$newLine"/>
                </xsl:if>
            </xsl:if>
        </xsl:for-each>
    </xsl:template>

    <xsl:template match="timestamp">
        <xsl:variable name="startTime" select="startTime/@iso8601"/>
        <xsl:variable name="endTime" select="endTime/@iso8601"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="substring(translate($endTime, 'TZ', ' '), 1, 23)"/><xsl:text>+00:00</xsl:text><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="substring(translate($startTime, 'TZ', ' '), 1, 23)"/><xsl:text>+00:00</xsl:text><xsl:value-of select="$delimiter"/>
    </xsl:template>

    <xsl:template match="trackname"><!--SKIP TRACKNAME--></xsl:template>

    <!-- confidence,text -->
    <xsl:template match="SpeechToTextResult">
        <xsl:value-of select="$intType"/><xsl:value-of select="confidence"/><xsl:value-of select="$delimiter"/>
        <xsl:value-of select="$stringType"/><xsl:value-of select="text"/>
    </xsl:template>

</xsl:stylesheet>