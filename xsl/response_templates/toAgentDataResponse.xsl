<?xml version='1.0'?>
<!--

    Copyright 2021-2025 Open Text.

    The only warranties for products and services of Open Text and its
    affiliates and licensors ("Open Text") are as may be set forth in the
    express warranty statements accompanying such products and services.
    Nothing herein should be construed as constituting an additional
    warranty. Open Text shall not be liable for technical or editorial
    errors or omissions contained herein. The information contained herein
    is subject to change without notice.

    Except as specifically indicated otherwise, this document contains
    confidential information and a valid license is required for possession,
    use or copying. If this work is provided to the U.S. Government,
    consistent with FAR 12.211 and 12.212, Commercial Computer Software,
    Computer Software Documentation, and Technical Data for Commercial Items
    are licensed to the U.S. Government under vendor's standard commercial
    license.

-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
  <xsl:output indent="yes"/>
  <xsl:key name="list" match="record" use="OrOperationData/OCRResultAndImage/image/imagedata | OrOperationData/OrOperationData/OCRResultAndImage/image/imagedata" />
  <xsl:key name="subfieldlist" match="record" use="concat(OrOperationData/OrOperationData/OCRResultAndImage/image/imagedata, '|', OrOperationData/originaltrackname)" />

  <xsl:template match="/">
    <autnresponse xmlns:autn="http://schemas.autonomy.com/aci/">
      <action>
        <xsl:value-of select="/autnresponse/action" />
      </action>
      <response>
        <xsl:value-of select="/autnresponse/response" />
      </response>
      <responsedata>
        <actions>
          <action>
            <status>
              <xsl:value-of select="/autnresponse/responsedata/actions/action/status" />
            </status>
            <output>
              <xsl:if test="/autnresponse/responsedata/actions/action/output/record/CombineOperationData/combinedRecords/record[OCRResult]">
                <xsl:copy>
                  <image>
                    <xsl:apply-templates select="/autnresponse/responsedata/actions/action/output/record/CombineOperationData/combinedRecords/record[OCRResult]"/>
                  </image>
                </xsl:copy>
              </xsl:if>
              <xsl:if test="/autnresponse/responsedata/actions/action/output/record/CombineOperationData/combinedRecords/record/CombineOperationData/combinedRecords/record[OCRResult]">
                <xsl:copy>
                  <image>
                    <xsl:apply-templates select="/autnresponse/responsedata/actions/action/output/record/CombineOperationData/combinedRecords/record/CombineOperationData/combinedRecords/record[OCRResult]"/>
                  </image>
                </xsl:copy>
              </xsl:if>
              <xsl:if test="/autnresponse/responsedata/actions/action/output/record/OrOperationData[OCRResultAndImage] | /autnresponse/responsedata/actions/action/output/record/OrOperationData/OrOperationData[OCRResultAndImage]">
                <xsl:copy>
                  <xsl:for-each select="/autnresponse/responsedata/actions/action/output/record[generate-id(.)=generate-id(key('list', OrOperationData/OCRResultAndImage/image/imagedata))]/OrOperationData/OCRResultAndImage/image/imagedata | /autnresponse/responsedata/actions/action/output/record[generate-id(.)=generate-id(key('list', OrOperationData/OrOperationData/OCRResultAndImage/image/imagedata))]/OrOperationData/OrOperationData/OCRResultAndImage/image/imagedata">
                    <image>
                      <xsl:for-each select="key('list', .)[OrOperationData[OrOperationData]][generate-id(.)=generate-id(key('subfieldlist', concat(OrOperationData/OrOperationData/OCRResultAndImage/image/imagedata, '|', OrOperationData/originaltrackname)))]">
                        <record>
                          <trackname>
                            <xsl:value-of select="trackname"/>
                          </trackname>
                          <!-- response-group(root) trackname -->
                          <OrOperationData>
                            <originaltrackname>
                              <xsl:value-of select="OrOperationData/originaltrackname"/>
                              <!-- sub-group trackname -->
                            </originaltrackname>
                            <inputPin>
                              <xsl:value-of select="OrOperationData/inputPin"/>
                            </inputPin>
                            <!-- use first item in sub-group inputPin. It will be free as the item by itself will not be output. -->
                            <OCRResultAndImage>
                              <id>00000000-0000-0000-0000-000000000000</id>
                              <text>
                                <!-- Concantenate ocr text results in sub-group -->
                                <xsl:variable name="textConcat">
                                  <xsl:for-each select="key('subfieldlist', concat(OrOperationData/OrOperationData/OCRResultAndImage/image/imagedata, '|', OrOperationData/originaltrackname))/OrOperationData/OrOperationData/OCRResultAndImage/text">
                                    <xsl:sort select="../../inputPin"/>
                                    <!-- sort by sub-items inputPin -->
                                    <xsl:if test="position() > 1">
                                      <xsl:text> </xsl:text>
                                    </xsl:if>
                                    <xsl:value-of select="."/>
                                  </xsl:for-each>
                                </xsl:variable>
                                <xsl:value-of select="normalize-space($textConcat)" />
                              </text>
                              <confidence>
                                <!-- Average confidence in sub-group -->
                                <xsl:value-of select="round(sum(key('subfieldlist', concat(OrOperationData/OrOperationData/OCRResultAndImage/image/imagedata, '|', OrOperationData/originaltrackname))/OrOperationData/OrOperationData/OCRResultAndImage/confidence) div count(key('subfieldlist', concat(OrOperationData/OrOperationData/OCRResultAndImage/image/imagedata, '|', OrOperationData/originaltrackname))/OrOperationData/OrOperationData/OCRResultAndImage/confidence))"/>
                              </confidence>
                              <block>-1</block>
                            </OCRResultAndImage>
                          </OrOperationData>
                        </record>
                      </xsl:for-each>
                      <xsl:for-each select="key('list', .)">
                        <xsl:if test="OrOperationData[OCRResultAndImage]">
                          <!-- Only response-group(root) records. Each sub-group is amalgamated into its own '<record>' above. -->
                          <xsl:apply-templates select="."/>
                        </xsl:if>
                      </xsl:for-each>
                    </image>
                  </xsl:for-each>
                </xsl:copy>
              </xsl:if>
              <xsl:if test="/autnresponse/responsedata/actions/action/output/record[./OCRResult/source = 'image']">
                <xsl:copy>
                  <image>
                    <xsl:apply-templates select="/autnresponse/responsedata/actions/action/output/record[./OCRResult/source = 'image']"/>
                  </image>
                </xsl:copy>
              </xsl:if>
              <xsl:if test="/autnresponse/responsedata/actions/action/output/record[ObjectRecognitionResult]">
                <xsl:copy>
                  <xsl:apply-templates select="/autnresponse/responsedata/actions/action/output/record[ObjectRecognitionResult]"/>
                </xsl:copy>
              </xsl:if>
              <xsl:if test="/autnresponse/responsedata/actions/action/output/record[ProxyAndUUIDData]">
                <xsl:copy>
                  <xsl:apply-templates select="/autnresponse/responsedata/actions/action/output/record[ProxyAndUUIDData]"/>
                </xsl:copy>
              </xsl:if>
            </output>
          </action>
        </actions>
      </responsedata>
    </autnresponse>
  </xsl:template>

  <!-- don't copy these, when they're found, there is no output -->
  <xsl:template match="metadata"/>
  <xsl:template match="pageNumber"/>
  <xsl:template match="region"/>
  <xsl:template match="angle"/>
  <xsl:template match="source"/>
  <xsl:template match="image"/>

  <!-- @* matches any attribute node on the current element, node() matches any child nodes of the current element -->
  <xsl:template match="@*|node()">
    <!-- shallow copy... only copy the node you're on (be that attribute or child node) -->
    <xsl:copy>
      <!-- apply this template to any other attribute or child nodes found -->
      <xsl:apply-templates select="@*|node()"/>
    </xsl:copy>
  </xsl:template>

</xsl:stylesheet>
