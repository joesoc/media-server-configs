<?xml version='1.0'?>
<!-- This XSL converts OCR results (document mode only) to Markdown (paragraphs, headings, and tables). 
     It must receive OCRTableResult and OCRResult records. Either of Result or WordResult tracks will work. E.g.
     [WriteMD]
     Type = xml
     Input = OCR.Result, OCR.TableResult
     XMLOutputPath = output/%source.filename%.md
     XSLTemplate = toHTML_OCR.xsl
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
<xsl:output method="text" encoding="UTF-8" indent="no"/>

    <!-- Silence unwanted elements -->
    <xsl:template match="text()"/>

    <!-- Top-level outputs Markdown structure -->
    <xsl:template match="/output">
        <xsl:for-each select="results/track/record/OCRResult">
            <xsl:variable name="thisBlock" select="block"/>
            <xsl:variable name="firstId" select="//OCRResult[block=$thisBlock]/id"/>
            <!-- Split results into blocks -->
            <xsl:if test="contains($firstId, id)">
                <xsl:choose>
                    <xsl:when test="contains(source, 'table')">
                        <xsl:for-each select="//OCRTableResult[block=$thisBlock]">
                            <xsl:for-each select="row">
                                <xsl:text>|</xsl:text><xsl:apply-templates /><xsl:text>&#10;</xsl:text>
                                <xsl:if test="position() = 1">
                                    <!-- Markdown requires line of dashes and vertical lines after first table row -->
                                    <xsl:text>|</xsl:text>
                                    <xsl:for-each select="cell">
                                        <xsl:text>---|</xsl:text>
                                        <xsl:call-template name="columnspan">
                                            <xsl:with-param name="sep" select="'---|'"/>
                                        </xsl:call-template>
                                    </xsl:for-each>
                                    <xsl:text>&#10;</xsl:text>
                                </xsl:if>
                            </xsl:for-each>
                        </xsl:for-each>
                        <xsl:text>&#10;</xsl:text>
                    </xsl:when>
                    <xsl:otherwise>
                        <!-- Headings -->
                        <xsl:choose>
                            <xsl:when test="contains(source, 'heading1')">
                                <xsl:text># </xsl:text>
                            </xsl:when>
                            <xsl:when test="contains(source, 'heading2')">
                                <xsl:text>## </xsl:text>
                            </xsl:when>
                            <xsl:when test="contains(source, 'heading3')">
                                <xsl:text>### </xsl:text>
                            </xsl:when>
                        </xsl:choose>
                        <xsl:choose>
                            <xsl:when test="//record[substring(trackname, string-length(trackname)-6)='.Result']/OCRResult[block=$thisBlock]">
                                <xsl:for-each select="//record[substring(trackname, string-length(trackname)-6)='.Result']/OCRResult[block=$thisBlock]">
                                    <xsl:call-template name="escape-markdown">
                                        <xsl:with-param name="unescaped" select="text"/>
                                    </xsl:call-template>
                                    <xsl:text>  &#10;</xsl:text>
                                </xsl:for-each>
                            </xsl:when>
                            <xsl:when test="//record[substring(trackname, string-length(trackname)-10)='.WordResult']/OCRResult[block=$thisBlock]">
                                <xsl:for-each select="//record[substring(trackname, string-length(trackname)-10)='.WordResult']/OCRResult[block=$thisBlock]">
                                    <xsl:variable name="lineId" select="parentID"/>
                                    <xsl:variable name="firstWordId" select="//OCRResult[parentID=$lineId]/id"/>
                                    <xsl:if test="contains($firstWordId, id)">
                                        <xsl:call-template name="wordstext">
                                            <xsl:with-param name="id" select="$lineId"/>
                                        </xsl:call-template>
                                        <xsl:text> &#10;</xsl:text>
                                    </xsl:if>
                                </xsl:for-each>
                            </xsl:when>
                        </xsl:choose>
                        <xsl:text>&#10;</xsl:text>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:if>
        </xsl:for-each>
    </xsl:template>

    <!-- WordResult has one record per word, so join together with spaces. Words in same line/cell have same parentID -->
    <xsl:template name="wordstext">
        <xsl:param name="id"/>
        <xsl:for-each select="//OCRResult[parentID=$id]">
            <xsl:call-template name="escape-markdown">
                <xsl:with-param name="unescaped" select="text"/>
            </xsl:call-template>
            <xsl:text> </xsl:text>
        </xsl:for-each>
    </xsl:template>

    <xsl:template name="columnspan">
        <xsl:param name="sep"/>
        <xsl:choose>
            <xsl:when test="columnSpan = 2"><xsl:value-of select="$sep"/></xsl:when>
            <xsl:when test="columnSpan = 3"><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/></xsl:when>
            <xsl:when test="columnSpan = 4"><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/></xsl:when>
            <xsl:when test="columnSpan = 5"><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/></xsl:when>
            <xsl:when test="columnSpan = 6"><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/></xsl:when>
            <xsl:when test="columnSpan = 7"><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/><xsl:value-of select="$sep"/></xsl:when>
        </xsl:choose>
    </xsl:template>

    <!-- Surround each <cell> within a <row> by '|'. Multi-column cells not properly supported by Markdown - add extra '|'s instead .
         Non-empty cells refer to the contained text by <OCRResultID> which is used to find the text from another track.
      -->
    <xsl:template match="cell">
        <xsl:variable name="id" select="OCRResultID"/>
        <!-- If the Result track is attached, use the text from that, if not fall back in turn to the WordResult track. -->
        <xsl:text> </xsl:text>
        <xsl:choose>
            <xsl:when test="//record[substring(trackname, string-length(trackname)-6)='.Result']/OCRResult[id=$id]">
                <xsl:call-template name="escape-markdown">
                    <xsl:with-param name="unescaped" select="//OCRResult[id=$id]/text" />
                </xsl:call-template>
                <xsl:text> </xsl:text>
            </xsl:when>
            <xsl:when test="//record[substring(trackname, string-length(trackname)-10)='.WordResult']/OCRResult[parentID=$id]">
                <xsl:call-template name="wordstext">
                    <xsl:with-param name="id" select="$id"/>
                </xsl:call-template>
            </xsl:when>
        </xsl:choose>
        <xsl:text>|</xsl:text>
        <xsl:call-template name="columnspan">
            <xsl:with-param name="sep" select="'|'"/>
        </xsl:call-template>
    </xsl:template>

    <!-- Template to find and replace char with backslash + char -->
    <xsl:template name="escape-char">
        <xsl:param name="text"/>
        <xsl:param name="char"/>
        <xsl:choose>
            <xsl:when test="contains($text,$char)">
                <xsl:value-of select="substring-before($text,$char)"/>
                <xsl:text>\</xsl:text><xsl:value-of select="$char"/>
                <xsl:call-template name="escape-char">
                    <xsl:with-param name="text" select="substring-after($text,$char)"/>
                    <xsl:with-param name="char" select="$char"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$text"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- Template to escape special Markdown characters in text -->
    <xsl:template name="escape-markdown">
        <xsl:param name="unescaped"/>
        <!-- Replace each special character with a backslash + char -->
        <xsl:variable name="escbackslash">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$unescaped"/>
                <xsl:with-param name="char" select="'\'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="ea">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$escbackslash"/>
                <xsl:with-param name="char" select="'!'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="eb">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$ea"/>
                <xsl:with-param name="char" select="'#'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="ec">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$eb"/>
                <xsl:with-param name="char" select="'('" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="ed">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$ec"/>
                <xsl:with-param name="char" select="')'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="ee">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$ed"/>
                <xsl:with-param name="char" select="'*'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="ef">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$ee"/>
                <xsl:with-param name="char" select="'+'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="eg">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$ef"/>
                <xsl:with-param name="char" select="'-'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="eh">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$eg"/>
                <xsl:with-param name="char" select="'.'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="ei">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$eh"/>
                <xsl:with-param name="char" select="'['" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="ej">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$ei"/>
                <xsl:with-param name="char" select="']'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="ek">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$ej"/>
                <xsl:with-param name="char" select="'_'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="el">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$ek"/>
                <xsl:with-param name="char" select="'{'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="em">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$ek"/>
                <xsl:with-param name="char" select="'|'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="en">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$em"/>
                <xsl:with-param name="char" select="'}'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="eo">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$en"/>
                <xsl:with-param name="char" select="'&lt;'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="escaped">
            <xsl:call-template name="escape-char">
                <xsl:with-param name="text" select="$eo"/>
                <xsl:with-param name="char" select="'&gt;'" />
            </xsl:call-template>
        </xsl:variable>
        <xsl:value-of select="$escaped" />
    </xsl:template>

</xsl:stylesheet>
