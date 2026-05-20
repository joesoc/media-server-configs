<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"  xmlns:xs="http://www.w3.org/2001/XMLSchema" version="1.0">
    <xsl:output method="text" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>

    <xsl:template match="/output">
        <xsl:text>#DREREFERENCE </xsl:text><xsl:value-of select="/output/metadata/segment/uuid"/><xsl:text>&#10;</xsl:text>
        <xsl:text>#DRECONTENT&#10; </xsl:text><xsl:apply-templates select="results/track/xs:schema/xs:complexType[@name='SpeechToTextResult']/../../record/*"><xsl:with-param name="delimiter"><xsl:text> </xsl:text></xsl:with-param></xsl:apply-templates><xsl:text>&#10;</xsl:text>
        <xsl:text>#DREENDDOC&#10;</xsl:text>
    </xsl:template>

    <xsl:template match="SpeechToTextResult">
        <xsl:param name="delimiter">|</xsl:param>
        <xsl:if test="text != '&lt;s&gt;' and text != '&lt;SIL&gt;' and text != '&lt;Music/Noise&gt;' ">
            <xsl:value-of select="text"/><xsl:value-of select="$delimiter"/>
        </xsl:if>
    </xsl:template>

    <!--DO NOTHING-->
    <xsl:template match="*[substring(@name, string-length(@name) -4) = 'Event']"/>
    <xsl:template match="timestamp"/>
    <xsl:template match="trackname"/>
    <xsl:template match="originaltrackname"/>

</xsl:stylesheet>