<?xml version='1.0'?>
<!--
    toACTDriverLicence.xsl
    Inspects OCR results and, for records identified as an Australian Capital
    Territory Driver Licence, extracts the document type, state, date of birth,
    and licence number.

    Usage in session config:
        [WriteXML]
        Type = xml
        Input = OCR.Result
        XMLOutputPath = output/%source.filename%.xml
        XSLTemplate = toACTDriverLicence.xsl
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
    <xsl:output method="xml" omit-xml-declaration="no" encoding="UTF-8" indent="yes"/>

    <!-- Silence anything not explicitly matched -->
    <xsl:template match="text()"/>

    <!-- Root: emit one <documents> wrapper around all matched records -->
    <xsl:template match="/output">
        <documents>
            <xsl:apply-templates select="results/track/record/OCRResult"/>
        </documents>
    </xsl:template>

    <xsl:template match="OCRResult">
        <!-- Collapse whitespace so substring operations work regardless of
             newlines or multiple spaces produced by the OCR engine -->
        <xsl:variable name="raw"  select="text"/>
        <xsl:variable name="text" select="normalize-space($raw)"/>

        <!-- Identification check: must contain both key phrases -->
        <xsl:if test="contains($text, 'AUSTRALIAN CAPITAL TERRITORY')
                  and (contains($text, 'DRIVER LICENCE') or contains($text, 'DRIVER LICENSE'))">

            <!-- ── Date of Birth ─────────────────────────────────────────────
                 OCR line: "Date of Birth O5APR1991 …"
                 After normalize-space the value is the token between
                 "Date of Birth " and the next space.                        -->
            <xsl:variable name="dob_tail"   select="substring-after($text, 'Date of Birth ')"/>
            <xsl:variable name="dob"        select="substring-before($dob_tail, ' ')"/>

            <!-- ── Licence Number ───────────────────────────────────────────
                 OCR line: "Licence No. 0148103 …"
                 After normalize-space the value is the token between
                 "Licence No. " and the next space.                          -->
            <xsl:variable name="lic_tail"   select="substring-after($text, 'Licence No. ')"/>
            <xsl:variable name="licence_no" select="substring-before($lic_tail, ' ')"/>

            <document>
                <document_type>Driver's Licence</document_type>
                <state>Australian Capital Territory</state>
                <date_of_birth><xsl:value-of select="$dob"/></date_of_birth>
                <licence_number><xsl:value-of select="$licence_no"/></licence_number>
            </document>
        </xsl:if>
    </xsl:template>

</xsl:stylesheet>
