<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:xs="http://www.w3.org/2001/XMLSchema" version="1.0">
    <xsl:output method="text" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>

    <xsl:template match="importantRecord" />

    <xsl:template match="BarcodeResult|BarcodeResultAndImage|OCRResult|OCRResultAndImage|character|SpeechToTextResult|TextSegmentationData|ImageDescriptionResult|ImageDescriptionResultAndImage">
        <xsl:value-of select="text"/><xsl:text>&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="text()" />

</xsl:stylesheet>
