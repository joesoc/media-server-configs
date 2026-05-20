<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0" xmlns:xs="http://www.w3.org/2001/XMLSchema">

    <!--OUTPUT PLAIN TEXT-->
    <xsl:output method="text" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>

    <!--STRIP WHITESPACE-->
    <xsl:strip-space elements="*"/>

    <!--MAIN-->
    <xsl:variable name="newLine"><xsl:text>&#10;</xsl:text></xsl:variable>

    <xsl:variable name="segmentStartTime">
        <xsl:value-of select="/output/metadata/segment/startTime"/>
    </xsl:variable>

    <xsl:template match="/output">
        <xsl:apply-templates select="results/track/xs:schema/xs:complexType"/>
    </xsl:template>

    <!--DO NOTHING-->
    <xsl:template match="xs:complexType[@name!='TextSegmentationData']"/>

    <!--PROCESS RECORDS-->
    <xsl:template match="xs:complexType[@name='TextSegmentationData']">
        <xsl:for-each select="../../record">
            <xsl:number/>
            <xsl:value-of select="$newLine"/>
            <xsl:apply-templates select="timestamp"/>
            <xsl:apply-templates select="TextSegmentationData"/>
        </xsl:for-each>
    </xsl:template>

    <xsl:template match="timestamp">
        <xsl:call-template name="uSec-to-SRT">
            <xsl:with-param name="uSec" select="startTime - $segmentStartTime" />
        </xsl:call-template>
        <xsl:text> --> </xsl:text>
        <xsl:call-template name="uSec-to-SRT">
            <xsl:with-param name="uSec" select="endTime - $segmentStartTime" />
        </xsl:call-template>
        <xsl:value-of select="$newLine"/>
    </xsl:template>

    <xsl:template name="uSec-to-SRT">
        <xsl:param name="uSec"/>

        <xsl:choose>
            <xsl:when test="$uSec &gt; 0">

                <xsl:variable name="mSec" select="$uSec div 1000"/>
                <xsl:variable name="H" select="floor($mSec div 3600000)"/>
                <xsl:variable name="M" select="floor($mSec mod 3600000 div 60000)"/>
                <xsl:variable name="S" select="floor($mSec mod 60000 div 1000)"/>
                <xsl:variable name="MS" select="$mSec - floor($mSec div 1000) * 1000"/>

                <xsl:value-of select="concat(format-number($H, '00'), format-number($M, ':00'), format-number($S, ':00'))" />
                <xsl:text>,</xsl:text>
                <xsl:value-of select="format-number($MS, '000')" />

            </xsl:when>
            <xsl:otherwise>
                <xsl:text>00:00:00,000</xsl:text>
            </xsl:otherwise>
        </xsl:choose>

    </xsl:template>

    <xsl:template match="TextSegmentationData">
        <xsl:variable name="noS">
            <xsl:call-template name="string-replace-all">
                <xsl:with-param name="original" select="text" />
                <xsl:with-param name="replace" select="'&lt;s&gt;'" />
                <xsl:with-param name="by" select="'...'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="noSIL">
            <xsl:call-template name="string-replace-all">
                <xsl:with-param name="original" select="$noS" />
                <xsl:with-param name="replace" select="'&lt;SIL&gt;'" />
                <xsl:with-param name="by" select="'...'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="oneMUSIC">
            <xsl:call-template name="string-replace-all">
                <xsl:with-param name="original" select="$noSIL" />
                <xsl:with-param name="replace" select="'&lt;Music&gt; &lt;Music&gt;'" />
                <xsl:with-param name="by" select="'&lt;Music&gt;'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="oneEllipsis">
            <xsl:call-template name="string-replace-all">
                <xsl:with-param name="original" select="$oneMUSIC" />
                <xsl:with-param name="replace" select="'... ...'" />
                <xsl:with-param name="by" select="'...'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:value-of select="$oneEllipsis"/>
        <xsl:value-of select="$newLine"/>
        <xsl:value-of select="$newLine"/>
    </xsl:template>

    <xsl:template name="string-replace-all">
        <xsl:param name="original" />
        <xsl:param name="replace" />
        <xsl:param name="by" />
        <xsl:choose>
            <xsl:when test="contains($original, $replace)">
                <xsl:variable name="updated">
                    <xsl:value-of select="substring-before($original,$replace)" />
                    <xsl:value-of select="$by" />
                    <xsl:value-of select="substring-after($original,$replace)" />
                </xsl:variable>
                <xsl:call-template name="string-replace-all">
                    <xsl:with-param name="original" select="$updated" />
                    <xsl:with-param name="replace" select="$replace" />
                    <xsl:with-param name="by" select="$by" />
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$original" />
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

</xsl:stylesheet>
