<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="1.0"
                xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

    <xsl:output method="xml" indent="yes" encoding="UTF-8" omit-xml-declaration="yes"/>

    <!-- Muenchian deduplication: collapse repeated OCR results that share the same id -->
    <xsl:key name="ocr-by-id" match="OCRResult" use="id"/>

    <!-- XSLT 1.0 helper: recursively strips path segments to return the filename -->
    <xsl:template name="last-path-segment">
        <xsl:param name="path"/>
        <xsl:choose>
            <xsl:when test="contains($path, '/')">
                <xsl:call-template name="last-path-segment">
                    <xsl:with-param name="path" select="substring-after($path, '/')"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$path"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template match="/">
        <adds>
            <add>
                <document>

                    <!-- Unique Reference -->
                    <reference>
                        <xsl:value-of select="/output/metadata/segment/uuid"/>
                    </reference>

                    <!-- Title -->
                    <DRETITLE>
                        <xsl:choose>
                            <xsl:when test="(//ObjectRecognitionResult)[1]/identity/identifier != ''">
                                <xsl:value-of select="(//ObjectRecognitionResult)[1]/identity/identifier"/>
                                <xsl:text> </xsl:text>
                                <xsl:choose>
                                    <xsl:when test="//record[trackname='OCR_ACT_DL_Number.Result']/OCRResult/text">
                                        <xsl:value-of select="//record[trackname='OCR_ACT_DL_Number.Result']/OCRResult/text"/>
                                    </xsl:when>
                                    <xsl:when test="//record[trackname='OCR_NSW_DL_Number.Result']/OCRResult/text">
                                        <xsl:value-of select="//record[trackname='OCR_NSW_DL_Number.Result']/OCRResult/text"/>
                                    </xsl:when>
                                    <xsl:when test="//record[trackname='OCR_VIC_DL_Number.Result']/OCRResult/text">
                                        <xsl:value-of select="//record[trackname='OCR_VIC_DL_Number.Result']/OCRResult/text"/>
                                    </xsl:when>
                                    <xsl:when test="//record[trackname='OCR_WA_DL_Licence_Number.Result']/OCRResult/text">
                                        <xsl:value-of select="//record[trackname='OCR_WA_DL_Licence_Number.Result']/OCRResult/text"/>
                                    </xsl:when>
                                    <xsl:when test="//record[trackname='OCR_NT_DL-LicenceNumber.Result']/OCRResult/text">
                                        <xsl:value-of select="//record[trackname='OCR_NT_DL-LicenceNumber.Result']/OCRResult/text"/>
                                    </xsl:when>
                                    <xsl:when test="//record[trackname='OCR_SA_DL-LicenceNumber.Result']/OCRResult/text">
                                        <xsl:value-of select="//record[trackname='OCR_SA_DL-LicenceNumber.Result']/OCRResult/text"/>
                                    </xsl:when>
                                    <xsl:when test="//record[trackname='OCR_AU_MC-MedicareNumber.Result']/OCRResult/text">
                                        <xsl:value-of select="//record[trackname='OCR_AU_MC-MedicareNumber.Result']/OCRResult/text"/>
                                    </xsl:when>
                                    <xsl:when test="//record[trackname='OCR_AU_PPT-PassportNumber.Result']/OCRResult/text">
                                        <xsl:value-of select="//record[trackname='OCR_AU_PPT-PassportNumber.Result']/OCRResult/text"/>
                                    </xsl:when>
                                </xsl:choose>
                            </xsl:when>
                            <xsl:otherwise>
                                <xsl:text>UNIDENTIFIED</xsl:text>
                            </xsl:otherwise>
                        </xsl:choose>
                    </DRETITLE>

                    <!-- Source Information -->
                    <SOURCE>
                        <xsl:value-of select="/output/metadata/session/source"/>
                    </SOURCE>
                    <FILENAME>
                        <xsl:call-template name="last-path-segment">
                            <xsl:with-param name="path" select="/output/metadata/session/source"/>
                        </xsl:call-template>
                    </FILENAME>

                    <!-- Driver Licence Details -->
                    <LICENSE_TYPE>
                        <xsl:choose>
                            <xsl:when test="(//ObjectRecognitionResult)[1]/identity/identifier != ''">
                                <xsl:value-of select="(//ObjectRecognitionResult)[1]/identity/identifier"/>
                            </xsl:when>
                            <xsl:otherwise>UNKNOWN</xsl:otherwise>
                        </xsl:choose>
                    </LICENSE_TYPE>
                    
                    <LICENSE_CONFIDENCE>
                        <xsl:value-of select="(//ObjectRecognitionResult)[1]/identity/confidence"/>
                    </LICENSE_CONFIDENCE>

                    <!-- ACT Driver Licence (only shown when LICENSE_TYPE is ACT_DL) -->
                    <xsl:if test="(//ObjectRecognitionResult)[1]/identity/identifier = 'ACT_DL'">
                        <ACT_DL_NUMBER>
                            <xsl:value-of select="//record[trackname='OCR_ACT_DL_Number.Result']/OCRResult/text"/>
                        </ACT_DL_NUMBER>
                        <ACT_CONFIDENCE>
                            <xsl:value-of select="//record[trackname='OCR_ACT_DL_Number.Result']/OCRResult/confidence"/>
                        </ACT_CONFIDENCE>
                    </xsl:if>

                    <!-- NSW Driver Licence (only shown when LICENSE_TYPE is NSW_DL) -->
                    <xsl:if test="(//ObjectRecognitionResult)[1]/identity/identifier = 'NSW_DL'">
                        <!-- When multiple OCR results exist for the same inputPin, pick the one
                             whose text contains the greatest number of digit characters -->
                        <xsl:variable name="best_nsw_text">
                            <xsl:for-each select="//record[trackname='OCR_NSW_DL_Number.Result']/OCRResult">
                                <xsl:sort select="string-length(text) - string-length(translate(text, '0123456789', ''))"
                                          data-type="number" order="descending"/>
                                <xsl:if test="position() = 1">
                                    <xsl:value-of select="text"/>
                                </xsl:if>
                            </xsl:for-each>
                        </xsl:variable>
                        <xsl:variable name="best_nsw_confidence">
                            <xsl:for-each select="//record[trackname='OCR_NSW_DL_Number.Result']/OCRResult">
                                <xsl:sort select="string-length(text) - string-length(translate(text, '0123456789', ''))"
                                          data-type="number" order="descending"/>
                                <xsl:if test="position() = 1">
                                    <xsl:value-of select="confidence"/>
                                </xsl:if>
                            </xsl:for-each>
                        </xsl:variable>
                        <NSW_DL_NUMBER>
                            <xsl:value-of select="$best_nsw_text"/>
                        </NSW_DL_NUMBER>
                        <NSW_CONFIDENCE>
                            <xsl:value-of select="$best_nsw_confidence"/>
                        </NSW_CONFIDENCE>
                        <NSW_DL_EXPIRY>
                            <!-- Select the text from the OCR result with the largest fontSize.
                                 Multiple results can be returned (e.g. a tiny noise fragment
                                 before the large date text); the date line always has the
                                 biggest font, so sorting descending picks it reliably. -->
                            <xsl:for-each select="//record[trackname='OCR_NSW_DL_Expiry.Result']/OCRResult">
                                <xsl:sort select="number(fontSize)" data-type="number" order="descending"/>
                                <xsl:if test="position() = 1">
                                    <xsl:value-of select="text"/>
                                </xsl:if>
                            </xsl:for-each>
                        </NSW_DL_EXPIRY>
                        <NSW_DL_DOB>
                            <!-- Same font-size selection strategy as NSW_DL_EXPIRY. -->
                            <xsl:for-each select="//record[trackname='OCR_NSW_DL_DOB.Result']/OCRResult">
                                <xsl:sort select="number(fontSize)" data-type="number" order="descending"/>
                                <xsl:if test="position() = 1">
                                    <xsl:value-of select="text"/>
                                </xsl:if>
                            </xsl:for-each>
                        </NSW_DL_DOB>
                        <NSW_DL_ADDRESS>
                            <!-- Concatenate all address OCR tokens (street line then suburb line)
                                 in document order, separated by spaces. Deduplicate by id first. -->
                            <xsl:for-each select="//record[trackname='OCR_NSW_DL_Address.Result']/OCRResult[generate-id() = generate-id(key('ocr-by-id', id)[1])]">
                                <xsl:if test="position() > 1"><xsl:text> </xsl:text></xsl:if>
                                <xsl:value-of select="text"/>
                            </xsl:for-each>
                        </NSW_DL_ADDRESS>
                        <NSW_DL_NAME>
                            <!-- Concatenate all name OCR tokens then strip any leading/trailing
                                 punctuation artefacts (e.g. a "." from the banner bottom edge).
                                 translate() removes period characters (which never appear in
                                 an Australian DL name); normalize-space() collapses whitespace. -->
                            <xsl:variable name="nsw_name_raw">
                                <xsl:for-each select="//record[trackname='OCR_NSW_DL_Name.Result']/OCRResult[generate-id() = generate-id(key('ocr-by-id', id)[1])]">
                                    <xsl:if test="position() > 1"><xsl:text> </xsl:text></xsl:if>
                                    <xsl:value-of select="text"/>
                                </xsl:for-each>
                            </xsl:variable>
                            <xsl:value-of select="normalize-space(translate($nsw_name_raw, '.', ''))"/>
                        </NSW_DL_NAME>
                    </xsl:if>

                    <!-- QLD Driver Licence (only shown when LICENSE_TYPE is QLD_DL) -->
                    <xsl:if test="(//ObjectRecognitionResult)[1]/identity/identifier = 'QLD_DL'">
                        <QLD_DL_NUMBER>
                            <xsl:value-of select="//record[trackname='OCR_QLD_DL_Number.Result']/OCRResult/text"/>
                        </QLD_DL_NUMBER>
                        <QLD_CONFIDENCE>
                            <xsl:value-of select="//record[trackname='OCR_QLD_DL_Number.Result']/OCRResult/confidence"/>
                        </QLD_CONFIDENCE>
                    </xsl:if>

                    <!-- TAS Driver Licence (only shown when LICENSE_TYPE is TAS_DL) -->
                    <xsl:if test="(//ObjectRecognitionResult)[1]/identity/identifier = 'TAS_DL'">
                        <TAS_DL_NUMBER>
                            <xsl:value-of select="(//record[trackname='OCR_TAS_DL_Number.Result']/OCRResult/text)[1]"/>
                        </TAS_DL_NUMBER>
                        <TAS_CONFIDENCE>
                            <xsl:value-of select="//record[trackname='OCR_TAS_DL_Number.Result']/OCRResult/confidence"/>
                        </TAS_CONFIDENCE>
                        <TAS_DL_NAME>
                            <!-- fontSize filter: banner-fringe artefacts (e.g. "LG" from "AUSTRALIA")
                                 read at fontSize~9, real name chars are ~24-26. Threshold 15 excludes noise. -->
                            <xsl:for-each select="//record[trackname='OCR_TAS_DL_Name.Result']/OCRResult[generate-id() = generate-id(key('ocr-by-id', id)[1])][fontSize > 15]">
                                <xsl:if test="position() > 1"><xsl:text> </xsl:text></xsl:if>
                                <xsl:value-of select="text"/>
                            </xsl:for-each>
                        </TAS_DL_NAME>
                    </xsl:if>

                    <!-- VIC_DL Driver Licence -->
                    <xsl:if test="(//ObjectRecognitionResult)[1]/identity/identifier = 'VIC_DL'">
                        <VIC_DL_NUMBER>
                            <xsl:value-of select="//record[trackname='OCR_VIC_DL_Number.Result']/OCRResult/text"/>
                        </VIC_DL_NUMBER>
                        <VIC_DL_CONFIDENCE>
                            <xsl:value-of select="//record[trackname='OCR_VIC_DL_Number.Result']/OCRResult/confidence"/>
                        </VIC_DL_CONFIDENCE>
                        <VIC_DL_NAME>
                            <xsl:for-each select="//record[trackname='OCR_VIC_DL_Name.Result']/OCRResult[generate-id() = generate-id(key('ocr-by-id', id)[1])]">
                                <xsl:if test="position() > 1"><xsl:text> </xsl:text></xsl:if>
                                <xsl:value-of select="text"/>
                            </xsl:for-each>
                        </VIC_DL_NAME>
                    </xsl:if>

                    <!-- WA_DL Driver Licence -->
                    <xsl:if test="(//ObjectRecognitionResult)[1]/identity/identifier = 'WA_DL'">
                        <WA_DL_LICENCE_NUMBER>
                            <xsl:value-of select="//record[trackname='OCR_WA_DL_Licence_Number.Result']/OCRResult/text"/>
                        </WA_DL_LICENCE_NUMBER>
                        <WA_DL_CONFIDENCE>
                            <xsl:value-of select="//record[trackname='OCR_WA_DL_Licence_Number.Result']/OCRResult/confidence"/>
                        </WA_DL_CONFIDENCE>
                        <WA_DL_NAME>
                            <xsl:for-each select="//record[trackname='OCR_WA_DL_Name.Result']/OCRResult[generate-id() = generate-id(key('ocr-by-id', id)[1])]">
                                <xsl:if test="position() > 1"><xsl:text> </xsl:text></xsl:if>
                                <xsl:value-of select="text"/>
                            </xsl:for-each>
                        </WA_DL_NAME>
                    </xsl:if>

                    <!-- NT_DL Driver Licence -->
                    <xsl:if test="(//ObjectRecognitionResult)[1]/identity/identifier = 'NT_DL'">
                        <NT_DL_NUMBER>
                            <xsl:value-of select="//record[trackname='OCR_NT_DL-LicenceNumber.Result']/OCRResult/text"/>
                        </NT_DL_NUMBER>
                        <NT_DL_CONFIDENCE>
                            <xsl:value-of select="//record[trackname='OCR_NT_DL-LicenceNumber.Result']/OCRResult/confidence"/>
                        </NT_DL_CONFIDENCE>
                        <NT_DL_NAME>
                            <xsl:for-each select="//record[trackname='OCR_NT_DL-Names.Result']/OCRResult[generate-id() = generate-id(key('ocr-by-id', id)[1])]">
                                <xsl:if test="position() > 1"><xsl:text> </xsl:text></xsl:if>
                                <xsl:value-of select="text"/>
                            </xsl:for-each>
                        </NT_DL_NAME>
                    </xsl:if>

                    <!-- SA_DL Driver Licence -->
                    <xsl:if test="(//ObjectRecognitionResult)[1]/identity/identifier = 'SA_DL'">
                        <SA_DL_NUMBER>
                            <xsl:value-of select="//record[trackname='OCR_SA_DL-LicenceNumber.Result']/OCRResult/text"/>
                        </SA_DL_NUMBER>
                        <SA_DL_CONFIDENCE>
                            <xsl:value-of select="//record[trackname='OCR_SA_DL-LicenceNumber.Result']/OCRResult/confidence"/>
                        </SA_DL_CONFIDENCE>
                        <SA_DL_NAME>
                            <xsl:for-each select="//record[trackname='OCR_SA_DL-Names.Result']/OCRResult[generate-id() = generate-id(key('ocr-by-id', id)[1])]">
                                <xsl:if test="position() > 1"><xsl:text> </xsl:text></xsl:if>
                                <xsl:value-of select="text"/>
                            </xsl:for-each>
                        </SA_DL_NAME>
                    </xsl:if>

                    <!-- AU_MC Medicare Card -->
                    <xsl:if test="(//ObjectRecognitionResult)[1]/identity/identifier = 'AU_MC'">
                        <AU_MC_MEDICARE_NUMBER>
                            <xsl:value-of select="//record[trackname='OCR_AU_MC-MedicareNumber.Result']/OCRResult/text"/>
                        </AU_MC_MEDICARE_NUMBER>
                        <AU_MC_CONFIDENCE>
                            <xsl:value-of select="//record[trackname='OCR_AU_MC-MedicareNumber.Result']/OCRResult/confidence"/>
                        </AU_MC_CONFIDENCE>
                        <AU_MC_NAME>
                            <xsl:for-each select="//record[trackname='OCR_AU_MC-Names.Result']/OCRResult[generate-id() = generate-id(key('ocr-by-id', id)[1])]">
                                <xsl:if test="position() > 1"><xsl:text> </xsl:text></xsl:if>
                                <xsl:value-of select="text"/>
                            </xsl:for-each>
                        </AU_MC_NAME>
                    </xsl:if>

                    <!-- AU_PPT Australian Passport -->
                    <xsl:if test="(//ObjectRecognitionResult)[1]/identity/identifier = 'AU_PPT'">
                        <AU_PPT_PASSPORT_NUMBER>
                            <xsl:value-of select="//record[trackname='OCR_AU_PPT-PassportNumber.Result']/OCRResult/text"/>
                        </AU_PPT_PASSPORT_NUMBER>
                        <AU_PPT_CONFIDENCE>
                            <xsl:value-of select="//record[trackname='OCR_AU_PPT-PassportNumber.Result']/OCRResult/confidence"/>
                        </AU_PPT_CONFIDENCE>
                        <AU_PPT_NAME>
                            <xsl:for-each select="//record[trackname='OCR_AU_PPT-Names.Result']/OCRResult[generate-id() = generate-id(key('ocr-by-id', id)[1])]">
                                <xsl:if test="position() > 1"><xsl:text> </xsl:text></xsl:if>
                                <xsl:value-of select="text"/>
                            </xsl:for-each>
                        </AU_PPT_NAME>
                    </xsl:if>

                    <!-- Unknown document (no matching DL/passport type identified).
                         Populated when the non-ID-card fallback OCR path fires.
                         Emits all DL/passport fields as empty so downstream consumers
                         always see a consistent schema. -->
                    <xsl:if test="not(//ObjectRecognitionResult) or (//ObjectRecognitionResult)[1]/identity/identifier = ''">
                        <!-- All DL/passport fields set to null -->
                        <ACT_DL_NUMBER/>
                        <ACT_CONFIDENCE/>
                        <ACT_DL_NAME/>
                        <ACT_DL_ADDRESS/>
                        <NSW_DL_NUMBER/>
                        <NSW_CONFIDENCE/>
                        <NSW_DL_EXPIRY/>
                        <NSW_DL_DOB/>
                        <NSW_DL_ADDRESS/>
                        <NSW_DL_NAME/>
                        <QLD_DL_NUMBER/>
                        <QLD_CONFIDENCE/>
                        <QLD_DL_NAME/>
                        <QLD_DL_ADDRESS/>
                        <TAS_DL_NUMBER/>
                        <TAS_CONFIDENCE/>
                        <TAS_DL_NAME/>
                        <VIC_DL_NUMBER/>
                        <VIC_DL_CONFIDENCE/>
                        <VIC_DL_NAME/>
                        <WA_DL_LICENCE_NUMBER/>
                        <WA_DL_CONFIDENCE/>
                        <WA_DL_NAME/>
                        <NT_DL_NUMBER/>
                        <NT_DL_CONFIDENCE/>
                        <NT_DL_NAME/>
                        <SA_DL_NUMBER/>
                        <SA_DL_CONFIDENCE/>
                        <SA_DL_NAME/>
                        <AU_MC_MEDICARE_NUMBER/>
                        <AU_MC_CONFIDENCE/>
                        <AU_MC_NAME/>
                        <AU_PPT_PASSPORT_NUMBER/>
                        <AU_PPT_CONFIDENCE/>
                        <AU_PPT_NAME/>
                        <!-- Concatenate all OCR tokens from the non-ID-card whole-document
                             OCR fallback, deduplicated by OCR result id. -->
                        <UNIDENTIFIED_DOCUMENT_CONTENTS>
                            <xsl:for-each select="//record[trackname='OCR_NonIDCard-WholeDocument.Result']/OCRResult[generate-id() = generate-id(key('ocr-by-id', id)[1])]">
                                <xsl:if test="position() > 1"><xsl:text> </xsl:text></xsl:if>
                                <xsl:value-of select="text"/>
                            </xsl:for-each>
                        </UNIDENTIFIED_DOCUMENT_CONTENTS>
                    </xsl:if>

                    <!-- Metadata -->
                    <DREDATE>
                        <xsl:value-of select="format-number(/output/metadata/segment/currentTime/utcMicroSeconds div 1000000, '#')"/>
                    </DREDATE>

                    <CONTENT_TYPE>
                        <xsl:choose>
                            <xsl:when test="(//ObjectRecognitionResult)[1]/identity/identifier = 'AU_PPT'">passport</xsl:when>
                            <xsl:when test="(//ObjectRecognitionResult)[1]/identity/identifier = 'AU_MC'">medicare_card</xsl:when>
                            <xsl:when test="//record[trackname='ObjectRecognition.Result']">driver_licence</xsl:when>
                            <xsl:otherwise>unknown_document</xsl:otherwise>
                        </xsl:choose>
                    </CONTENT_TYPE>

                </document>
            </add>
        </adds>
    </xsl:template>

</xsl:stylesheet>