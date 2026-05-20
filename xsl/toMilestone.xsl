<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
<xsl:output method="xml" version="1.0" omit-xml-declaration="no" encoding="utf-8" indent="no"/>

    <xsl:template match="*">
        <xsl:apply-templates select="track/record/FaceRecognitionResult"/>
        <xsl:apply-templates select="track/record/FaceRecognitionResultAndImage"/>
        <xsl:apply-templates select="track/record/NumberPlateResult"/>
        <xsl:apply-templates select="track/record/NumberPlateResultAndImage"/>
        <xsl:apply-templates select="track/record/SceneAnalysisResult"/>
        <xsl:apply-templates select="track/record/SceneAnalysisResultAndImage"/>
    </xsl:template>

    <xsl:template match="SceneAnalysisResult|SceneAnalysisResultAndImage">       
        <AnalyticsEvent xmlns="urn:milestone-systems">
            <xsl:variable name="score" select="object/alarm/score"/>
            <xsl:variable name="confidence" select='format-number($score div 100, "0.00")'/>
            <xsl:variable name="color" select="object/color"/>
            <xsl:call-template name="formeventheader">
                <xsl:with-param name="type" select="'ISAS'" />
                <xsl:with-param name="location" select="../engineDetails/config/location" />
                <xsl:with-param name="isotime" select="../timestamp/peakTime/@iso8601" />
                <xsl:with-param name="guid" select="../engineDetails/config/guid" />
                <xsl:with-param name="message" select="object/alarm/category" />
                <xsl:with-param name="tag" select="$score"/>
            </xsl:call-template>
            <ObjectList>
                <Object>
                    <Confidence><xsl:value-of select="$confidence"/></Confidence>
                    <AlarmTrigger>true</AlarmTrigger>
                    <Color><xsl:value-of select="$color"/></Color>
                    <xsl:call-template name="formboundingbox"></xsl:call-template>
                    <Polygon>
                        <Closed>true</Closed>
                        <Color><A>255</A><R>255</R><G>0</G><B>0</B></Color>
                        <PointList>
                            <xsl:apply-templates select="object/boundingpoly/*">
                                <xsl:with-param name="framewidth" select="../engineDetails/extraData/framewidth" />
                                <xsl:with-param name="frameheight" select="../engineDetails/extraData/frameheight" />
                            </xsl:apply-templates>
                        </PointList>
                    </Polygon>
                    <Motion>
                        <Path>
                            <Closed>false</Closed>
                            <Color><A>255</A><R>0</R><G>0</G><B>255</B></Color>
                            <PointList>
                                <xsl:apply-templates select="object/history/historypoint/*">
                                    <xsl:with-param name="framewidth" select="../engineDetails/extraData/framewidth" />
                                    <xsl:with-param name="frameheight" select="../engineDetails/extraData/frameheight" />
                                </xsl:apply-templates>
                            </PointList>
                        </Path>
                    </Motion>
                </Object>
            </ObjectList>
        <Vendor>
            <Name>Micro Focus Surveillance</Name>
        </Vendor>
        </AnalyticsEvent>
    </xsl:template>

    <xsl:template match="NumberPlateResult|NumberPlateResultAndImage">
        <xsl:variable name="score" select="numberplate/score"/>
        <xsl:variable name="confidence" select='format-number($score div 100, "0.00")'/>
        <AnalyticsEvent xmlns="urn:milestone-systems">
            <xsl:call-template name="formeventheader">
                <xsl:with-param name="type" select="'ANPR'" />
                <xsl:with-param name="location" select="../engineDetails/config/location" />
                <xsl:with-param name="isotime" select="../timestamp/peakTime/@iso8601" />
                <xsl:with-param name="guid" select="../engineDetails/config/guid" />
                <xsl:with-param name="message" select="'ANPR'" />
                <xsl:with-param name="tag" select="$score"/>
            </xsl:call-template>

            <ObjectList>
                <Object>
                    <Confidence><xsl:value-of select="$confidence"/></Confidence>
                    <Value><xsl:value-of select="numberplate/plateread"/></Value>
                    <AlarmTrigger>true</AlarmTrigger>
                    <xsl:call-template name="formboundingbox"></xsl:call-template>
                    <Polygon>
                        <Closed>true</Closed>
                        <Color><A>255</A><R>255</R><G>0</G><B>0</B></Color>
                        <PointList>
                            <xsl:apply-templates select="numberplate/plateregion/*">
                                <xsl:with-param name="framewidth" select="../engineDetails/extraData/framewidth" />
                                <xsl:with-param name="frameheight" select="../engineDetails/extraData/frameheight" />
                            </xsl:apply-templates>
                        </PointList>
                    </Polygon>
                </Object>
            </ObjectList>
        <Vendor>
            <Name>Micro Focus Surveillance</Name>
        </Vendor>
        </AnalyticsEvent>
    </xsl:template>

    <xsl:template match="FaceRecognitionResult|FaceRecognitionResultAndImage">
        <xsl:choose>
            <xsl:when test="identity/identifier">
                <xsl:variable name="score" select="identity/confidence"/>
                <xsl:variable name="confidence" select='format-number($score div 100, "0.00")'/>

                <AnalyticsEvent xmlns="urn:milestone-systems">
                    <xsl:call-template name="formeventheader">
                        <xsl:with-param name="type" select="'FACE'" />
                        <xsl:with-param name="location" select="../engineDetails/config/location" />
                        <xsl:with-param name="isotime" select="../timestamp/peakTime/@iso8601" />
                        <xsl:with-param name="guid" select="../engineDetails/config/guid" />
                        <xsl:with-param name="message" select="identity/database" />
                        <xsl:with-param name="tag" select="$score"/>
                    </xsl:call-template>

                    <ObjectList>
                        <Object>
                            <Confidence><xsl:value-of select="$confidence"/></Confidence>
                            <Value><xsl:value-of select="identity/identifier"/></Value>
                            <AlarmTrigger>true</AlarmTrigger>
                            <xsl:call-template name="formboundingbox"></xsl:call-template>
                            <Polygon>
                                <Closed>true</Closed>
                                <Color><A>255</A><R>255</R><G>0</G><B>0</B></Color>
                                <PointList>
                                    <xsl:call-template name="recttopoly">
                                        <xsl:with-param name="root" select='face/region' />
                                        <xsl:with-param name="framewidth" select='../engineDetails/extraData/framewidth' />
                                        <xsl:with-param name="frameheight" select='../engineDetails/extraData/frameheight' />
                                    </xsl:call-template>
                                </PointList>
                            </Polygon>
                        </Object>
                    </ObjectList>
                <Vendor>
                    <Name>Micro Focus Surveillance</Name>
                </Vendor>
                </AnalyticsEvent>
            </xsl:when>
            <xsl:otherwise>
                <AnalyticsEvent xmlns="urn:milestone-systems">
                    <xsl:variable name="confidence" select="'0'" />
                    <xsl:call-template name="formeventheader">
                        <xsl:with-param name="type" select="'FACE'" />
                        <xsl:with-param name="location" select="../engineDetails/config/location" />
                        <xsl:with-param name="isotime" select="../timestamp/peakTime/@iso8601" />
                        <xsl:with-param name="guid" select="../engineDetails/config/guid" />
                        <xsl:with-param name="message" select="'NOT IN DATABASE'" />
                        <xsl:with-param name="tag" select="''" />
                    </xsl:call-template>

                    <ObjectList>
                        <Object>
                            <Confidence><xsl:value-of select="$confidence"/></Confidence>
                            <Value>Unknown person</Value>
                            <AlarmTrigger>true</AlarmTrigger>
                            <xsl:call-template name="formboundingbox"></xsl:call-template>
                            <Polygon>
                                <Closed>true</Closed>
                                <Color><A>255</A><R>255</R><G>0</G><B>0</B></Color>
                                <PointList>
                                    <xsl:call-template name="recttopoly">
                                        <xsl:with-param name="root" select='face/region' />
                                        <xsl:with-param name="framewidth" select='../engineDetails/extraData/framewidth' />
                                        <xsl:with-param name="frameheight" select='../engineDetails/extraData/frameheight' />
                                    </xsl:call-template>
                                </PointList>
                            </Polygon>
                        </Object>
                    </ObjectList>
                    <Vendor>
                        <Name>Micro Focus Surveillance</Name>
                    </Vendor>
                </AnalyticsEvent>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template match="point" xmlns="urn:milestone-systems">
        <xsl:param name="framewidth" />
        <xsl:param name="frameheight" />
        <xsl:variable name="xin" select = "x"/>
        <xsl:variable name="yin" select = "y"/>
        <xsl:variable name="xout" select='format-number($xin div $framewidth, "0.000000")'/>
        <xsl:variable name="yout" select='format-number($yin div $frameheight, "0.000000")'/>
        <Point>
            <X><xsl:value-of select="$xout"/></X>
            <Y><xsl:value-of select="$yout"/></Y>
        </Point>
    </xsl:template>

    <xsl:template name="recttopoly" xmlns="urn:milestone-systems">
        <xsl:param name="framewidth" />
        <xsl:param name="frameheight" />
        <xsl:param name="root" />
        <xsl:variable name="leftin" select = "$root/left"/>
        <xsl:variable name="topin" select = "$root/top"/>
        <xsl:variable name="widthin" select = "$root/width"/>
        <xsl:variable name="heightin" select = "$root/height"/>
        <xsl:variable name="leftout" select='format-number($leftin div $framewidth, "0.000000")'/>
        <xsl:variable name="topout" select='format-number($topin div $frameheight, "0.000000")'/>
        <xsl:variable name="rightout" select='format-number(($leftin + $widthin) div $framewidth, "0.000000")'/>
        <xsl:variable name="bottomout" select='format-number(($topin + $heightin) div $frameheight, "0.000000")'/>
        <Point>
            <X><xsl:value-of select="$leftout"/></X>
            <Y><xsl:value-of select="$topout"/></Y>
        </Point>
        <Point>
            <X><xsl:value-of select="$rightout"/></X>
            <Y><xsl:value-of select="$topout"/></Y>
        </Point>
        <Point>
            <X><xsl:value-of select="$rightout"/></X>
            <Y><xsl:value-of select="$bottomout"/></Y>
        </Point>
        <Point>
            <X><xsl:value-of select="$leftout"/></X>
            <Y><xsl:value-of select="$bottomout"/></Y>
        </Point>
    </xsl:template>

    <xsl:template name="formeventheader" xmlns="urn:milestone-systems">
        <xsl:param name = "type" />
        <xsl:param name = "location" />
        <xsl:param name = "isotime" />
        <xsl:param name = "message" />
        <xsl:param name = "guid" />
        <xsl:param name = "tag" />

        <EventHeader>
            <ID>00000000-0000-0000-0000-000000000000</ID>
            <Timestamp><xsl:value-of select="$isotime"/></Timestamp>
            <Class>Analytics</Class>
            <Type><xsl:value-of select="$type"/></Type>
            <Version>1.0</Version>
            <Priority>0</Priority>
            <Message><xsl:value-of select="$message"/></Message>
            <CustomTag><xsl:value-of select="$tag"/></CustomTag>
            <Source>
                <Name />
                <FQID>
                    <ObjectId><xsl:value-of select="$guid"/></ObjectId>
                    <FolderType>0</FolderType> 
                    <Kind>5135BA21-F1DC-4321-806A-6CE2017343C0</Kind>
                </FQID>
            </Source>
        </EventHeader>
        <StartTime><xsl:value-of select="$isotime"/></StartTime>
        <Location><xsl:value-of select="$location"/></Location>
    </xsl:template>

    <xsl:template name="formboundingbox" xmlns="urn:milestone-systems"><!--This doesnt seem to get drawn so just pass in any coordinates, it has to be done though or Milestone complains-->
        <BoundingBox>
            <Top>0</Top>
            <Left>0</Left>
            <Bottom>1</Bottom>
            <Right>1</Right>
            <Color><A>255</A><R>255</R><G>0</G><B>0</B></Color>
        </BoundingBox>
    </xsl:template>


</xsl:stylesheet>
