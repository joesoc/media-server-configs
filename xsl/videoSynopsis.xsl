<?xml version='1.0'?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
    <xsl:output method="text" version="4.0" omit-xml-declaration="yes" encoding="UTF-8" indent="yes"/>
	
	<xsl:template match="track" mode="exampleObjects">
		<xsl:for-each select="record">
			<xsl:sort select="timestamp/duration" data-type="number" order="descending"/>
			<xsl:if test="position() &lt;= 3">Id: <xsl:value-of select="ObjectClassRecognitionResult/id"/>, Class: <xsl:value-of select="ObjectClassRecognitionResult/classification/identifier"/>, Time In Scene: <xsl:value-of select="timestamp/startTime/@iso8601"/> - <xsl:value-of select="timestamp/endTime/@iso8601"/>
			<xsl:text>
		</xsl:text>
			</xsl:if>
		</xsl:for-each>
	</xsl:template>
	
	<xsl:template match="record" mode="face">
		<xsl:choose>
			<xsl:when test="FaceRecognitionResult/identity/identifier != ''"><xsl:value-of select="FaceRecognitionResult/identity/identifier"/></xsl:when>
			<xsl:otherwise>Unrecognised</xsl:otherwise>
		</xsl:choose>
	</xsl:template>
	
	<xsl:template match="track" mode="exampleFaces">
		<xsl:for-each select="record">
			<xsl:sort select="timestamp/duration" data-type="number" order="descending"/>
			<xsl:if test="position() &lt;= 3">Id: <xsl:value-of select="CombineOperationData/record0/FaceResult/id"/>, Identifier: <xsl:apply-templates select="CombineOperationData/combinedRecords/record" mode="face"/>, Time In Scene: <xsl:value-of select="timestamp/startTime/@iso8601"/> - <xsl:value-of select="timestamp/endTime/@iso8601"/>
			<xsl:text>
		</xsl:text>
			</xsl:if>
		</xsl:for-each>
	</xsl:template>
	
	<xsl:template match="track" mode="exampleRecognisedFaces">
		<xsl:for-each select="record">
			<xsl:sort select="sum(CombineOperationData/combinedRecords/record/timestamp/duration)" data-type="number" order="descending"/>
			<xsl:if test="position() &lt;= 3">Id: <xsl:value-of select="CombineOperationData/record0/CombineOperationData/record0/FaceResult/id"/>, Identifier: <xsl:apply-templates select="CombineOperationData/record0/CombineOperationData/combinedRecords/record" mode="face"/>, Appearances In Scene: <xsl:value-of select="count(CombineOperationData/combinedRecords/record)"/>, Total Time In Scene: <xsl:value-of select="floor(sum(CombineOperationData/combinedRecords/record/timestamp/duration) div 1000) div 1000"/>s<xsl:text>
		</xsl:text>
			</xsl:if>
		</xsl:for-each>
	</xsl:template>
	
	<xsl:template match="record" mode="vehicleModel">
		<xsl:choose>
			<xsl:when test="VehicleModelResult/vehiclemake != ''"><xsl:value-of select="VehicleModelResult/vehiclemake"/></xsl:when>
			<xsl:otherwise>Unrecognised model</xsl:otherwise>
		</xsl:choose>
	</xsl:template>
	
	<xsl:template match="record0" mode="numberPlate">
		<xsl:choose>
			<xsl:when test="NumberPlateResult/numberplate/plateread != ''"><xsl:value-of select="NumberPlateResult/numberplate/plateread"/></xsl:when>
			<xsl:otherwise>Unread Plate</xsl:otherwise>
		</xsl:choose>
	</xsl:template>
	
	<xsl:template match="track" mode="exampleVehicles">
		<xsl:for-each select="record">
			<xsl:sort select="timestamp/duration" data-type="number" order="descending"/>
			<xsl:if test="position() &lt;= 3">Id: <xsl:value-of select="CombineOperationData/record0/NumberPlateResult/id"/>, Number Plate: <xsl:apply-templates select="CombineOperationData/record0" mode="numberPlate"/>, Model: <xsl:apply-templates select="CombineOperationData/combinedRecords/record" mode="vehicleModel"/>, Time In Scene: <xsl:value-of select="timestamp/startTime/@iso8601"/> - <xsl:value-of select="timestamp/endTime/@iso8601"/>
			<xsl:text>
		</xsl:text>
			</xsl:if>
		</xsl:for-each>
	</xsl:template>
	
	<xsl:key name="classIdentifier" match="/output/results/track[@name='ObjectClassRecognitionEngine.Result']/record/ObjectClassRecognitionResult" use="classification/identifier"/>
	<xsl:template match="track" mode="identifierList">
		<xsl:for-each select="record/ObjectClassRecognitionResult[generate-id() = generate-id(key('classIdentifier',classification/identifier)[1])]">
			<xsl:if test="position() != 1 and classification/identifier!=''">, </xsl:if><xsl:value-of select="classification/identifier"/></xsl:for-each>
	</xsl:template>
	
	<xsl:key name="vehicleModelIdentifier" match="/output/results/track[@name='CombineVehicles.Output']/record/CombineOperationData/combinedRecords/record/VehicleModelResult" use="vehiclemake"/>
	<xsl:template match="track" mode="VehicleModelList">
		<xsl:for-each select="record/CombineOperationData/combinedRecords/record/VehicleModelResult[generate-id() = generate-id(key('vehicleModelIdentifier',vehiclemake)[1])]">
			<xsl:if test="position() != 1 and vehiclemake!=''">, </xsl:if><xsl:value-of select="vehiclemake"/></xsl:for-each>
	</xsl:template>
	
	<xsl:key name="vehicleTypeIdentifier" match="/output/results/track[@name='CombineVehicles.Output']/record/CombineOperationData/combinedRecords/record/VehicleModelResult" use="vehicletype"/>
	<xsl:template match="track" mode="VehicleTypeList">
		<xsl:for-each select="record/CombineOperationData/combinedRecords/record/VehicleModelResult[generate-id() = generate-id(key('vehicleTypeIdentifier',vehicletype)[1])]">
			<xsl:if test="position() != 1 and vehicletype!=''">, </xsl:if><xsl:value-of select="vehicletype"/></xsl:for-each>
	</xsl:template>
	
	<xsl:variable name="videoLength" select="/output/metadata/segment/duration"/>
	<xsl:template match="track" mode="numberInScene">
		<xsl:value-of select="floor(1000 * sum(record/timestamp/duration) div $videoLength) div 1000"/>
	</xsl:template>
	
	<xsl:variable name="numberOfObjects" select="count(/output/results/track[@name='ObjectClassRecognitionEngine.Result']/record)"/>
	<xsl:template match="track" mode="objectTimeInScene">
		<xsl:value-of select="floor(1000 * sum(record/timestamp/duration) div ($numberOfObjects * 1000000)) div 1000"/>s</xsl:template>

	<xsl:variable name="numberOfFaces" select="count(/output/results/track[@name='CombineFaces.Output']/record)"/>
	<xsl:template match="track" mode="faceTimeInScene">
		<xsl:value-of select="floor(1000 * sum(record/timestamp/duration) div ($numberOfFaces * 1000000)) div 1000"/>s</xsl:template>
	
	<xsl:variable name="numberOfVehicles" select="count(/output/results/track[@name='CombineVehicles.Output']/record)"/>
	<xsl:template match="track" mode="vehicleTimeInScene">
		<xsl:value-of select="floor(1000 * sum(record/timestamp/duration) div ($numberOfVehicles * 1000000)) div 1000"/>s</xsl:template>
	

    <xsl:template match="/output">Objects:
<xsl:choose>
<xsl:when test="count(/output/results/track[@name='ObjectClassRecognitionEngine.Result']/record)">	Classes Seen: <xsl:apply-templates select="results/track[@name='ObjectClassRecognitionEngine.Result']" mode="identifierList"/>
	Total Objects Seen: <xsl:value-of select="count(/output/results/track[@name='ObjectClassRecognitionEngine.Result']/record)"/> 
	Average Number Of Objects In Scene: <xsl:apply-templates select="results/track[@name='ObjectClassRecognitionEngine.Result']" mode="numberInScene"/>
	Average Length Of Objects In Scene: <xsl:apply-templates select="results/track[@name='ObjectClassRecognitionEngine.Result']" mode="objectTimeInScene"/>
	Examples:
		<xsl:apply-templates select="results/track[@name='ObjectClassRecognitionEngine.Result']" mode="exampleObjects"/></xsl:when>
<xsl:otherwise>	No Objects Found</xsl:otherwise>
</xsl:choose>

Faces:
<xsl:choose>
<xsl:when test="count(/output/results/track[@name='CombineFaces.Output']/record)">	Total Faces Seen: <xsl:value-of select="count(/output/results/track[@name='CombineFaces.Output']/record)"/> 
	Total Faces Recognised: <xsl:value-of select="count(/output/results/track[@name='DeduplicateEntities.Output']/record)"/>
	Average Number Of Faces In Scene: <xsl:apply-templates select="results/track[@name='CombineFaces.Output']" mode="numberInScene"/>
	Average Length Of Faces In Scene: <xsl:apply-templates select="results/track[@name='CombineFaces.Output']" mode="faceTimeInScene"/>
	<xsl:choose>
	<xsl:when test="count(/output/results/track[@name='DeduplicateEntities.Output']/record)">
	Recognised Examples:
		<xsl:apply-templates select="results/track[@name='DeduplicateEntities.Output']" mode="exampleRecognisedFaces"/></xsl:when>
	<xsl:otherwise>
	Unrecognised Examples:
		<xsl:apply-templates select="results/track[@name='CombineFaces.Output']" mode="exampleFaces"/>
	</xsl:otherwise>
	</xsl:choose></xsl:when>
<xsl:otherwise>	No Faces Found</xsl:otherwise>
</xsl:choose>
	
Vehicles:
<xsl:choose>
<xsl:when test="count(/output/results/track[@name='CombineVehicles.Output']/record)">	Vehicle Types Seen: <xsl:apply-templates select="results/track[@name='CombineVehicles.Output']" mode="VehicleTypeList"/>
	Models Seen: <xsl:apply-templates select="results/track[@name='CombineVehicles.Output']" mode="VehicleModelList"/>
	Total Vehicles Seen: <xsl:value-of select="count(/output/results/track[@name='CombineVehicles.Output']/record)"/> 
	Average Number Of Vehicles In Scene: <xsl:apply-templates select="results/track[@name='CombineVehicles.Output']" mode="numberInScene"/>
	Average Length Of Vehicles In Scene: <xsl:apply-templates select="results/track[@name='CombineVehicles.Output']" mode="vehicleTimeInScene"/>
	Examples:
		<xsl:apply-templates select="results/track[@name='CombineVehicles.Output']" mode="exampleVehicles"/></xsl:when>
<xsl:otherwise>	No Vehicles Found</xsl:otherwise>
</xsl:choose>
	
    </xsl:template>
</xsl:stylesheet>
