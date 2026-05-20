<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
    <xsl:output method="xml" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>

    <xsl:template match="/output">       
	<result>
	<xsl:copy-of select="/output/results/track/record//NumberPlateResult"/>
	<xsl:copy-of select="/output/results/track/record//VehicleModelResult"/>
	<xsl:copy-of select="/output/results/track/record//ColorClusterResult"/>
	</result>
    </xsl:template>
	
</xsl:stylesheet>
