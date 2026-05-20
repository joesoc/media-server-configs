function handleOCRResult(ocrResult)
	if(not ids[ocrResult.id.uuid]) then
		drawRectangle(ocrResult.region, 4, rgb(0, 255, 255)) 
		ids[ocrResult.id.uuid] = true
	end
end

function handleFaceResult(faceResult)
	if(not ids[faceResult.id.uuid]) then
		drawEllipse(faceResult.face.ellipse, 3, rgb(0, 255, 255)) 
		ids[faceResult.id.uuid] = true
	end
end

function handleSceneAnalysisResult(sceneAnalysisResult)
	if(not ids[sceneAnalysisResult.id]) then
		drawPolygon(sceneAnalysisResult.object.boundingpoly, 1, rgb(0 ,128, 0))
		drawRectangle(sceneAnalysisResult.object.boundingbox, 2, rgb(128 ,255, 128))
        drawGeometricPath(sceneAnalysisResult.object.history, 2, rgb(0 , 0, 255))
		ids[sceneAnalysisResult.id] = true
	end
end

function handleDemographicsResult(faceResult)
	if(not ids[faceResult.id.uuid]) then
		if ('Male' == faceResult.gender) then
			drawEllipse(faceResult.face.ellipse, 3, rgb(255, 128, 0)) -- orange
		elseif ('Female' == faceResult.gender) then
			drawEllipse(faceResult.face.ellipse, 3, rgb(64, 0, 128)) -- purple
		else
			drawEllipse(faceResult.face.ellipse, 3, rgb(128, 128, 128)) -- grey
		end
		ids[faceResult.id.uuid] = true
	end
end

function handleANPRResult(anprResult)
	
	if (anprResult.numberplate.plateregion.point[3]) then
		drawPolygon(anprResult.numberplate.plateregion, 3, rgb(255 ,255, 0))
	elseif (anprResult.numberplate.readregion.point[3]) then
		drawPolygon(anprResult.numberplate.readregion, 3, rgb(255 ,255, 0))
	end
end

function dispatchResult(record)
	if (record.OCRResultAndImage) then
		handleOCRResult(record.OCRResultAndImage)
	elseif (record.OCRResult) then
		handleOCRResult(record.OCRResult)
	elseif(record.FaceResultAndImage) then
		handleFaceResult(record.FaceResultAndImage)
	elseif(record.FaceResult) then
		handleFaceResult(record.FaceResult)
	elseif(record.DemographicsResult) then
		handleDemographicsResult(record.DemographicsResult)
	elseif(record.DemographicsResultAndImage) then
		handleDemographicsResult(record.DemographicsResultAndImage)
	elseif(record.NumberPlateResultAndImage) then
		handleANPRResult(record.NumberPlateResultAndImage)
	elseif(record.NumberPlateResult) then
		handleANPRResult(record.NumberPlateResult)
	elseif(record.SceneAnalysisResult) then
		handleSceneAnalysisResult(record.SceneAnalysisResult)
	elseif(record.SceneAnalysisResultAndImage) then
		handleSceneAnalysisResult(record.SceneAnalysisResult)
	end
end

function uncombine(record)
	if (record.CombineOperationData) then
		local i = 1 
		while (record.CombineOperationData.combinedRecords[i]) do 
			uncombine(record.CombineOperationData.combinedRecords[i])
			i = i + 1 
		end 
		uncombine(record.CombineOperationData.record0)
	else
		dispatchResult(record)
	end
end

function draw(record) 
	ids = {} -- only draw each record once (could appear multiple times in a combined record
	uncombine(record)
end