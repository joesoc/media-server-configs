<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
<xsl:output method="text" version="4.0" omit-xml-declaration="yes" encoding="utf-8" indent="no"/>

    <xsl:template match="text()" />

    <xsl:template match="records">
        <xsl:apply-templates select="/*"></xsl:apply-templates>
    </xsl:template>

    <xsl:template match="NumberPlateResult"><xsl:value-of select="numberplate/plateread"/></xsl:template>

    <xsl:template match="SceneAnalysisResult"><xsl:value-of select="object/alarm/category"/></xsl:template>

    <xsl:template match="FaceRecognitionResult"><xsl:value-of select="identity/identifier"/></xsl:template>

</xsl:stylesheet>