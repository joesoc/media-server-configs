<?xml version='1.0'?>
<!-- This XSL converts OCR results (document mode only) to HTML (paragraphs, headings, and tables). 
     It must receive OCRTableResult and OCRResult records. Either of Result or WordResult tracks will work. E.g.
     [WriteHTML]
     Type = xml
     Input = OCR.Result, OCR.TableResult
     XMLOutputPath = output/%source.filename%.html
     XSLTemplate = toHTML_OCR.xsl
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
<xsl:output method="html" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>

    <!-- Silence unwanted elements -->
    <xsl:template match="text()"/>

    <!-- Top-level outputs the HTML page structure -->
    <xsl:template match="/output">
        <html>
            <head>
                <style>
                    table {
                        margin: 5px;
                        border-collapse: collapse;
                        border: 2px solid black;
                    }
                    td,th {
                        border: 1px solid lightgrey;
                    }
                </style>
            </head>
            <body>
        <xsl:for-each select="results/track/record/OCRResult">
            <xsl:variable name="thisBlock" select="block"/>
            <xsl:variable name="firstId" select="//OCRResult[block=$thisBlock]/id"/>
            <!-- Split results into blocks -->
            <xsl:if test="contains($firstId, id)">
                <xsl:choose>
                    <xsl:when test="contains(source, 'table')">
                        <table>
                        <xsl:for-each select="//OCRTableResult[block=$thisBlock]">
                            <xsl:apply-templates />
                        </xsl:for-each>
                        </table>
                    </xsl:when>
                    <xsl:otherwise>
                        <!-- Headings or paragraph tags -->
                        <xsl:choose>
                            <xsl:when test="contains(source, 'heading1')">
                                <xsl:text disable-output-escaping="yes">&lt;h1&gt;</xsl:text>
                            </xsl:when>
                            <xsl:when test="contains(source, 'heading2')">
                                <xsl:text disable-output-escaping="yes">&lt;h2&gt;</xsl:text>
                            </xsl:when>
                            <xsl:when test="contains(source, 'heading3')">
                                <xsl:text disable-output-escaping="yes">&lt;h3&gt;</xsl:text>
                            </xsl:when>
                            <xsl:otherwise>
                                <xsl:text disable-output-escaping="yes">&lt;p&gt;</xsl:text>
                            </xsl:otherwise>
                        </xsl:choose>
                        <xsl:choose>
                            <xsl:when test="//record[substring(trackname, string-length(trackname)-6)='.Result']/OCRResult[block=$thisBlock]">
                                <xsl:for-each select="//record[substring(trackname, string-length(trackname)-6)='.Result']/OCRResult[block=$thisBlock]">
                                    <xsl:value-of select="text"/> <br/><xsl:text>&#10;</xsl:text>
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
                                        <br/><xsl:text>&#10;</xsl:text>
                                    </xsl:if>
                                </xsl:for-each>
                            </xsl:when>
                        </xsl:choose>                        
                        <!-- close headings/paragraph tags -->
                        <xsl:choose>
                            <xsl:when test="contains(source, 'heading1')">
                                <xsl:text disable-output-escaping="yes">&lt;/h1&gt;</xsl:text>
                            </xsl:when>
                            <xsl:when test="contains(source, 'heading2')">
                                <xsl:text disable-output-escaping="yes">&lt;/h2&gt;</xsl:text>
                            </xsl:when>
                            <xsl:when test="contains(source, 'heading3')">
                                <xsl:text disable-output-escaping="yes">&lt;/h3&gt;</xsl:text>
                            </xsl:when>
                            <xsl:otherwise>
                                <xsl:text disable-output-escaping="yes">&lt;/p&gt;</xsl:text>
                            </xsl:otherwise>
                        </xsl:choose>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:if>
        </xsl:for-each>
            </body>
        </html>
    </xsl:template>

    <!-- WordResult has one record per word, so join together with spaces. Words in same line/cell have same parentID -->
    <xsl:template name="wordstext">
        <xsl:param name="id"/>
        <xsl:for-each select="//OCRResult[parentID=$id]">
            <xsl:if test="position() != 1"><xsl:text> </xsl:text></xsl:if><xsl:value-of select="text"/>
        </xsl:for-each>
    </xsl:template>

    <!-- Each <row> within an <OCRTableResult> becomes a <tr> -->
    <xsl:template match="row">
        <tr>
        <xsl:apply-templates />
        </tr>
    </xsl:template>

    <!-- Each <cell> within a <row> becomes a <td>. The cell spans over a number of columns specified by the
         <columnSpan>. Non-empty cells refer to the contained text by <OCRResultID> which is used to find the text from
         another track.
      -->
    <xsl:template match="cell">
        <td colSpan="{columnSpan}">
        <xsl:variable name="id" select="OCRResultID"/>
        <!-- If the Result track is attached, use the text from that, if not fall back in turn to the WordResult track. -->
        <xsl:choose>
            <xsl:when test="//record[substring(trackname, string-length(trackname)-6)='.Result']/OCRResult[id=$id]">
                <xsl:value-of select="//OCRResult[id=$id]/text" />
            </xsl:when>
            <xsl:when test="//record[substring(trackname, string-length(trackname)-10)='.WordResult']/OCRResult[parentID=$id]">
                <xsl:call-template name="wordstext">
                    <xsl:with-param name="id" select="$id"/>
                </xsl:call-template>
            </xsl:when>
        </xsl:choose>
        </td>
    </xsl:template>

</xsl:stylesheet>
