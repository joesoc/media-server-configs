<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:xs="http://www.w3.org/2001/XMLSchema" version="1.0">
    <xsl:output method="text" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="no"/>
    
    <xsl:template match="/output">
		<xsl:text>{</xsl:text>
		<xsl:apply-templates select="." mode="processTag" />
		<xsl:text>}</xsl:text>
	</xsl:template>
	
	<xsl:template match="*" mode="processTag">
		<xsl:if test="count(preceding-sibling::*) &gt; 0">,</xsl:if>
		<xsl:choose>
			<xsl:when test="name() = name(preceding-sibling::*[1])">
				<xsl:apply-templates select="." mode="processContent" />
				<xsl:if test="name() != name(following-sibling::*[1])">
					<xsl:text>]</xsl:text>
				</xsl:if>
			</xsl:when>
			<xsl:otherwise>
				<xsl:text>"</xsl:text><xsl:value-of select="name()"/><xsl:text>":</xsl:text>
				<xsl:if test="name() = name(following-sibling::*[1])"><xsl:text>[</xsl:text></xsl:if>
				<xsl:apply-templates select="." mode="processContent" />
			</xsl:otherwise>
		</xsl:choose>
	</xsl:template>

	<xsl:template match="*" mode="processContent">
		<xsl:text>{</xsl:text>
		<xsl:apply-templates select="@*" mode="processAttribute" />
		<xsl:choose>
			<xsl:when test="count(child::*) > 0">
				<xsl:if test="count(@*) &gt; 0">,</xsl:if>
				<xsl:apply-templates select="./*" mode="processTag" />
			</xsl:when>
			<xsl:otherwise>
				<xsl:if test="text()">
					<xsl:if test="count(@*) &gt; 0">,</xsl:if>
					<xsl:text>"$":"</xsl:text>
					<xsl:call-template name="escapeText">
						<xsl:with-param name="string" select="."/>
					</xsl:call-template>
					<xsl:text>"</xsl:text>
				</xsl:if>
			</xsl:otherwise>
		</xsl:choose>
		<xsl:text>}</xsl:text>
	</xsl:template>
	
	<xsl:template match="@*" mode="processAttribute">
		<xsl:if test="position() > 1">,</xsl:if>
		<xsl:text>"@</xsl:text><xsl:value-of select="name()"/>":"<xsl:value-of select="."/><xsl:text>"</xsl:text>
	</xsl:template>

    <!-- Replace all occurences of a pattern within a string -->
    <xsl:template name="replaceAll">
        <xsl:param name="replace"/>
        <xsl:param name="with"/>
        <xsl:param name="in"/>
        <xsl:choose>
            <xsl:when test="contains($in,$replace)">
                <xsl:value-of select="substring-before($in,$replace)"/>
                <xsl:value-of select="$with"/>
                <xsl:call-template name="replaceAll">
                    <xsl:with-param name="replace" select="$replace"/>
                    <xsl:with-param name="with" select="$with"/>
                    <xsl:with-param name="in" select="substring-after($in,$replace)"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$in"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- Escape special characters so that they can be written within quotes in JSON -->
    <xsl:template name="escapeText">
        <xsl:param name="string"/>
        <xsl:call-template name="replaceAll">
            <xsl:with-param name="replace">&quot;</xsl:with-param>
            <xsl:with-param name="with">\&quot;</xsl:with-param>
            <xsl:with-param name="in">
                <xsl:call-template name="replaceAll">
					<xsl:with-param name="replace"><xsl:text>&#x9;</xsl:text></xsl:with-param>
                    <xsl:with-param name="with">\t</xsl:with-param>
                    <xsl:with-param name="in">
						<xsl:call-template name="replaceAll">
							<xsl:with-param name="replace"><xsl:text>&#xA;</xsl:text></xsl:with-param>
							<xsl:with-param name="with">\n</xsl:with-param>
							<xsl:with-param name="in">
								<xsl:call-template name="replaceAll">
									<xsl:with-param name="replace">\</xsl:with-param>
									<xsl:with-param name="with">\\</xsl:with-param>
									<xsl:with-param name="in" select="$string"/>
								</xsl:call-template>
							</xsl:with-param>
						</xsl:call-template>
					</xsl:with-param>
                </xsl:call-template>
            </xsl:with-param>
        </xsl:call-template>
    </xsl:template>

</xsl:stylesheet>
